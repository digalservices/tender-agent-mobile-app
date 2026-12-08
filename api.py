"""Backend API for the Tender Mitra mobile app.

Run it from this folder:
    .venv/Scripts/python -m uvicorn api:app --host 0.0.0.0 --port 8000

It reuses the web app's own code (dashboard_data scoring, firebase_store), so the phone and the website
always show the same tenders and scores. Secret keys (TenderDetail, Anthropic, Firebase admin) stay here
on the server - the phone app only sends its Firebase login token.

Every /api request must carry   Authorization: Bearer <Firebase ID token>
"""

from __future__ import annotations

import os
from datetime import date

from dotenv import load_dotenv
from fastapi import Depends, FastAPI, Header, HTTPException, Query, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import Response
from firebase_admin import auth as fb_auth

load_dotenv()

import bidassist_api  # noqa: E402
import dashboard_data  # noqa: E402  (needs .env loaded first)
import documents  # noqa: E402
import firebase_store as fb  # noqa: E402
import tender_sources  # noqa: E402
from agent import CLAUDE_MODEL  # noqa: E402

# The reference pages live under /api too, so they are reachable when this app is served by the website (asgi_app.py).
app = FastAPI(title="Tender Mitra API", docs_url="/api/docs", redoc_url=None, openapi_url="/api/openapi.json")

# Browsers (used while testing the app in Chrome) need CORS. Phones don't. Set CORS_ORIGINS to a
# comma-separated list in production; "*" is only for local testing.
_origins = [o.strip() for o in os.getenv("CORS_ORIGINS", "*").split(",") if o.strip()]
app.add_middleware(CORSMiddleware, allow_origins=_origins, allow_methods=["*"], allow_headers=["*"])


class Account:
    """The signed-in user, as proven by a verified Firebase ID token."""

    def __init__(self, uid: str, email: str, company: dict):
        self.uid, self.email, self.company = uid, email, company


def current_account(authorization: str = Header(default="")) -> Account:
    scheme, _, token = authorization.partition(" ")
    if scheme.lower() != "bearer" or not token:
        raise HTTPException(401, "Missing login token.")
    try:
        fb._db()  # makes sure the Firebase admin app is initialised
        decoded = fb_auth.verify_id_token(token)
    except Exception:
        raise HTTPException(401, "Your login has expired. Please log in again.") from None
    uid = decoded["uid"]
    try:
        company = fb.get_company(uid) or {}
    except fb.FirebaseError as e:
        raise HTTPException(503, str(e)) from None
    if fb.is_pending(company):
        raise HTTPException(403, "Your account is waiting for approval.")
    return Account(uid, decoded.get("email", ""), company)


def _row(t: dict) -> dict:
    """One scored tender as JSON (dates as ISO text, values in rupees crore as dashboard_data has them)."""
    left = dashboard_data.days_left(t)
    return {
        "id": t["id"],                       # the BID NO (the feed's ourrefno)
        "tender_no": t["tender_no"],
        "title": t["title"],
        "department": t["department"],
        "sub_department": t["sub_department"],
        "location": t["location"],
        "category": t["category"],
        "type": t["type"],
        "value_cr": t["value_cr"],
        "emd_cr": t["emd_cr"],
        "doc_cost_cr": t["doc_cost_cr"],
        "published": t["published"].isoformat() if t["published"] else None,
        "deadline": t["deadline"].isoformat() if t["deadline"] else None,
        "days_left": left,
        "closing_soon": dashboard_data.is_closing(t),
        "match": t["match"],
        "risk": t["risk"],
        "risk_reason": t.get("risk_reason") or "",
        "analysis": t["analysis"],
        "requirements": [{"label": label, "status": status} for label, status in t["requirements"]],
        "is_new": t["is_new"],
        "high_value": t["high_value"],
        "summary": t["summary"],
        "documents": [{"label": label, "have": have} for label, have in t["documents"]],
        "link": t["link"],
    }


@app.get("/health")
def health() -> dict:
    return {"ok": True, "source": dashboard_data.source_name(), "today": date.today().isoformat()}


@app.get("/api/tenders/live")
def live_tenders(q: str = Query("", max_length=200), state: list[str] = Query([], max_length=40),  # repeat it to search several states
                 days: int = Query(1825, ge=1, le=3650), sort: str = Query("Closing soonest", max_length=40),
                 page: int = Query(1, ge=1), size: int = Query(10, ge=1, le=25),
                 kind: list[str] = Query([], max_length=8),  # WORKS / SERVICES / GOODS / AUCTION (repeat for several)
                 due_from: str = Query("", max_length=10), due_to: str = Query("", max_length=10),  # bid deadline, yyyy-mm-dd
                 posted_from: str = Query("", max_length=10), posted_to: str = Query("", max_length=10),  # posting date
                 account: Account = Depends(current_account)) -> dict:
    """One page of the live BidAssist search (the Tenders tab searches all India, 10 at a time) scored against the
    signed-in company's profile. 404 when the live source is not switched on - the phone then uses /api/tenders."""
    if not dashboard_data.is_live():
        raise HTTPException(404, "Live search is not switched on on the server.")
    try:
        result = dashboard_data.live_page(
            account.company, q, tuple(s for s in state if s.strip()), days, sort, page, size,
            types=tuple(k.upper() for k in kind), due=bidassist_api.day_range_ms(due_from, due_to),
            posted=bidassist_api.day_range_ms(posted_from, posted_to))
    except tender_sources.BidAssistError as e:
        tender_sources.note_bidassist_down(e, account.uid)  # the next /api/tenders says live=false and lists TenderDetail's feed
        raise HTTPException(502, str(e)) from None
    return {"source": "BidAssist", "total": result["total"], "pages": result["pages"], "page": page,
            "tenders": [_row(t) for t in result["rows"]]}


@app.get("/api/tender-documents")
def tender_documents(link: str = Query(..., max_length=400), account: Account = Depends(current_account)) -> Response:
    """All files of a BidAssist tender as one ZIP. The tender's `link` is BidAssist's own address, which a phone or
    browser cannot open (it needs the account token only the server holds), so the server fetches the files."""
    tender_id = bidassist_api.tender_id_from_url(link)
    if not tender_id:
        raise HTTPException(404, "This tender's documents are not available through the app.")
    try:
        _, data = bidassist_api.download_documents(tender_id)
    except tender_sources.BidAssistError as e:
        raise HTTPException(502, str(e)) from None
    return Response(data, media_type="application/zip",
                    headers={"Content-Disposition": 'attachment; filename="tender_documents.zip"'})


@app.get("/api/tenders")
def list_tenders(account: Account = Depends(current_account)) -> dict:
    """Active tenders scored against the signed-in company's profile, best match first, plus the KPI counts."""
    if not dashboard_data.is_available():
        raise HTTPException(503, "No tender source is configured on the server.")
    try:
        rows = dashboard_data.tenders_for(account.company)
    except tender_sources.TenderDetailError as e:
        raise HTTPException(502, str(e)) from None
    except Exception as e:  # e.g. the BidAssist browser failed
        raise HTTPException(502, f"Could not load tenders: {e}") from None
    rows = sorted(rows, key=lambda t: (-t["match"], t["deadline"] or date.max))
    return {
        "source": dashboard_data.source_name(),
        "live": dashboard_data.is_live(),  # the Tenders tab then searches live, 10 at a time, instead of using this list
        "notice": tender_sources.source_notice(),  # e.g. BidAssist is down and TenderDetail stands in
        "kpis": [{"key": k["key"], "label": k["label"], "value": k["value"]} for k in dashboard_data.kpis(rows)],
        "tenders": [_row(t) for t in rows],
    }


# ---------------- letterhead and signature name ----------------

@app.put("/api/letterhead")
async def save_letterhead(request: Request, name: str = Query(..., min_length=1),
                          account: Account = Depends(current_account)) -> dict:
    """Save the company letterhead. The body is the raw file (.docx or .pdf). A PDF's first page is
    converted into a Word letterhead (header/footer bands), exactly as the website does."""
    data = await request.body()
    if not data:
        raise HTTPException(400, f"{name} is empty.")
    if len(data) > fb.MAX_FILE_BYTES:
        raise HTTPException(400, f"{name} is larger than {fb.MAX_FILE_BYTES // (1024 * 1024)} MB.")
    if name.lower().endswith(".pdf"):
        try:
            data = documents.pdf_letterhead_to_docx(data)
        except Exception as e:
            raise HTTPException(400, f"Couldn't read {name} as a letterhead PDF: {e}") from None
        name = name.rsplit(".", 1)[0] + ".docx"
    else:
        from docx import Document
        import io
        try:
            Document(io.BytesIO(data))
        except Exception:
            raise HTTPException(400, f"{name} isn't a Word file that can be opened. Save it as .docx and try again.") from None
    try:
        fb.save_letterhead(account.uid, name, data)
    except fb.FirebaseError as e:
        raise HTTPException(503, str(e)) from None
    return {"name": name, "size": len(data)}


@app.post("/api/signature-name")
async def read_signature_name(request: Request, account: Account = Depends(current_account)) -> dict:
    """The signatory's name as read from a signature picture (body = the image bytes). The same
    reading the website does on upload; "" when no name can be read. The user can correct it."""
    key = os.getenv("ANTHROPIC_API_KEY", "")
    data = await request.body()
    if not key or not data:
        return {"name": ""}
    import base64
    import io

    import anthropic
    from PIL import Image
    try:
        image = Image.open(io.BytesIO(data)).convert("RGB")
        image.thumbnail((1200, 1200))
        buf = io.BytesIO()
        image.save(buf, "PNG")
        hint = (account.company.get("contact_person") or "").strip()
        prompt = ("This picture is a person's signature, possibly with their name written or printed in it. "
                  "Read the person's full name and reply with ONLY that name in Title Case (for example "
                  "'Rajendra Kumar Digal'). If you cannot read a name, reply with exactly UNKNOWN. Do not "
                  "guess and do not explain.")
        if hint:
            prompt += (f" The company's contact person is '{hint}': use that only to settle letters you "
                       "cannot tell apart, and do not answer with it unless the signature really reads like it.")
        reply = anthropic.Anthropic(api_key=key).messages.create(
            model=CLAUDE_MODEL, max_tokens=60,
            messages=[{"role": "user", "content": [
                {"type": "image", "source": {"type": "base64", "media_type": "image/png",
                                             "data": base64.standard_b64encode(buf.getvalue()).decode("ascii")}},
                {"type": "text", "text": prompt}]}])
        text = "".join(b.text for b in reply.content if getattr(b, "type", "") == "text").strip().strip("'\"` .")
    except Exception:
        return {"name": ""}
    if not text or text.upper().startswith("UNKNOWN") or len(text) > 60 or any(c.isdigit() for c in text):
        return {"name": ""}
    return {"name": text}


# ---------------- sign-up (the mobile wizard; same steps and rules as the website's) ----------------
# The Firebase account itself is created by the phone (Firebase Authentication). Everything that must be
# trusted is done here: the company record - including its "pending" status - is written by the server, so a
# phone can never mark itself approved.

import base64 as _b64
import threading as _threading
import time as _time

from fastapi import BackgroundTasks
from starlette.concurrency import run_in_threadpool

import autofill as _autofill
import rag as _rag
import signup_ui as _su

_COMPANY_FIELDS = ("company_name", "business_type", "registration_number", "year_established", "gstin", "pan",
                   "udyam_number", "website", "annual_turnover_cr", "contact_person", "phone",
                   "products_services", "address", "city", "state", "pincode")
_MAX_AUTOFILL_FILES = 12
_MAX_AUTOFILL_BYTES = 25 * 1024 * 1024

_hits: dict[str, list[float]] = {}
_hits_lock = _threading.Lock()


def _limited(request: Request, key: str, max_calls: int, per_seconds: int) -> bool:
    """True when this client has already used its `max_calls` for `key` within the last `per_seconds`. The
    public sign-up calls (reading documents with AI, saving a help request) have no login to tie a limit to."""
    ip = (request.headers.get("x-forwarded-for", "").split(",")[0].strip()
          or (request.client.host if request.client else "?"))
    now = _time.time()
    with _hits_lock:
        recent = [t for t in _hits.get(f"{key}|{ip}", []) if now - t < per_seconds]
        if len(recent) >= max_calls:
            _hits[f"{key}|{ip}"] = recent
            return True
        recent.append(now)
        _hits[f"{key}|{ip}"] = recent
    return False


def verified_user(authorization: str = Header(default="")) -> tuple[str, str]:
    """(uid, email) from a valid Firebase login token. Unlike current_account this also accepts an account that
    is still being set up (no company record yet) or is waiting for approval."""
    scheme, _, token = authorization.partition(" ")
    if scheme.lower() != "bearer" or not token:
        raise HTTPException(401, "Missing login token.")
    try:
        fb._db()
        decoded = fb_auth.verify_id_token(token)
    except Exception:
        raise HTTPException(401, "Your login has expired. Please log in again.") from None
    return decoded["uid"], decoded.get("email", "")


def _clean_company(raw: dict) -> dict:
    """The details to store: only known fields, trimmed, in the same shapes the website saves."""
    def text(key: str) -> str:
        return str(raw.get(key) or "").strip()

    out = {k: text(k) for k in _COMPANY_FIELDS}
    out["gstin"], out["pan"], out["udyam_number"] = out["gstin"].upper(), out["pan"].upper(), out["udyam_number"].upper()
    out["phone"] = _su._phone_digits(out["phone"])
    year, turnover = raw.get("year_established"), raw.get("annual_turnover_cr")
    out["year_established"] = int(year) if str(year or "").isdigit() else None
    try:
        out["annual_turnover_cr"] = float(turnover) if turnover not in (None, "") else None
    except (TypeError, ValueError):
        out["annual_turnover_cr"] = None
    out["business_type"] = out["business_type"] or None
    out["state"] = out["state"] or None
    if isinstance(raw.get("directory_visible"), bool):  # "Show my company in the directory"; left alone when not sent
        out["directory_visible"] = raw["directory_visible"]
    registered = raw.get("registered_company")
    out["registered_company"] = registered if isinstance(registered, bool) else None
    known = set(_su.TENDER_DOCUMENT_LABELS)
    out["tender_documents"] = [k for k in (raw.get("tender_documents") or []) if isinstance(k, str) and k in known]
    return out


@app.post("/api/signup/profile")
def signup_profile(details: dict, user: tuple[str, str] = Depends(verified_user)) -> dict:
    """Save the company details for the signed-in new account. A new account starts as "pending" until an
    administrator approves it (fb.save_company never changes the status of an existing record)."""
    uid, email = user
    clean = _clean_company(details)
    errors = _su.validate_company({**clean, "business_type": clean["business_type"] or "",
                                   "state": clean["state"] or ""})
    if errors:
        raise HTTPException(400, " ".join(errors))
    try:
        status = fb.save_company(uid, email, clean)
    except fb.FirebaseError as e:
        raise HTTPException(503, str(e)) from None
    return {"status": status}


def _index_in_background(uid: str) -> None:
    try:
        _rag.index_pending(uid)
    except Exception:
        pass  # the documents are saved either way; they are analysed the next time the agent starts


@app.post("/api/signup/index")
def signup_index(background: BackgroundTasks, user: tuple[str, str] = Depends(verified_user)) -> dict:
    """Start analysing the documents the phone has just uploaded (done once per document, like on the website).
    Returns at once; the analysis continues on the server."""
    background.add_task(_index_in_background, user[0])
    return {"started": True}


@app.post("/api/signup/autofill")
async def signup_autofill(request: Request) -> dict:
    """Read company details out of the sign-up documents so the next steps open pre-filled. The body is JSON:
    {"files": [{"name": "...", "data": "<base64>"}]}. Open to everyone (there is no account yet), so it is
    limited per client and in size."""
    if _limited(request, "autofill", 10, 3600):
        raise HTTPException(429, "Too many requests. Please try again in a while.")
    try:
        body = await request.json()
        files = [(str(f["name"]), _b64.b64decode(f["data"])) for f in (body.get("files") or [])]
    except Exception:
        raise HTTPException(400, "The documents could not be read.") from None
    if not files or len(files) > _MAX_AUTOFILL_FILES or sum(len(d) for _, d in files) > _MAX_AUTOFILL_BYTES:
        raise HTTPException(400, f"Send between 1 and {_MAX_AUTOFILL_FILES} documents, 25 MB in all.")
    try:
        found = await run_in_threadpool(_autofill.extract_details, files)
    except _autofill.AutofillError as e:
        return {"values": {}, "note": str(e)}
    return {"values": _su._clean_autofill(found), "note": ""}


@app.post("/api/leads")
async def save_lead(request: Request) -> dict:
    """Someone with no tender documents yet asks for help preparing them (same as the website's help form)."""
    if _limited(request, "lead", 5, 3600):
        raise HTTPException(429, "Too many requests. Please try again in a while.")
    try:
        raw = await request.json()
    except Exception:
        raise HTTPException(400, "The request could not be read.") from None
    lead = {
        "name": str(raw.get("name") or "").strip()[:120],
        "phone": _su._phone_digits(str(raw.get("phone") or "")),
        "city": str(raw.get("city") or "").strip()[:80],
        "email": str(raw.get("email") or "").strip()[:160],
        "registered_company": raw.get("registered_company") if isinstance(raw.get("registered_company"), bool) else None,
        "documents_needed": [str(d)[:120] for d in (raw.get("documents_needed") or [])][:30],
        "note": str(raw.get("note") or "").strip()[:1000],
        "source": "signup_no_documents_mobile",
    }
    if not lead["name"]:
        raise HTTPException(400, "Enter your name.")
    if not _su.PHONE_RE.match(lead["phone"]):
        raise HTTPException(400, "Enter a valid 10-digit mobile number.")
    try:
        fb.save_lead(lead)
    except fb.FirebaseError as e:
        raise HTTPException(503, str(e)) from None
    return {"saved": True}


# ---------------- AI Analysis chat (see chat_api.py) ----------------
import chat_api  # noqa: E402

chat_api.register(app, current_account)


# ---------------- Agent Activity and Reports (see extras_api.py) ----------------
import extras_api  # noqa: E402

extras_api.register(app, current_account)


# ---------------- tender search and company directory (see search_api.py) ----------------
# These three addresses also accept a partner's API key (X-API-Key) in place of the Firebase login: see partner_keys.py.
import partner_keys  # noqa: E402
import search_api  # noqa: E402

search_api.register(app, partner_keys.account_dep(current_account, Account), _row)


# ---------------- tender source / BidAssist token for the phone (see tender_admin_api.py) ----------------
import tender_admin_api  # noqa: E402

tender_admin_api.register(app, current_account)


# ---------------- mobile OTP sign-in and the free Bid Check (see bid_check_api.py) ----------------
import bid_check_api  # noqa: E402

bid_check_api.register(app, current_account, _limited)
