import base64, json, os, time
from io import BytesIO
from PIL import Image
from collections import defaultdict
from typing import Any
from fastapi import FastAPI, File, Form, Header, HTTPException, UploadFile, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from openai import AsyncOpenAI

APP_TOKEN = os.environ.get("JCC_SESSION_TOKEN", "")
MODEL = os.environ.get("OPENAI_VISION_MODEL", "gpt-6.1-terra")
MAX_FRAME_BYTES = int(os.environ.get("MAX_FRAME_BYTES", "2200000"))
MIN_FRAME_INTERVAL = float(os.environ.get("MIN_FRAME_INTERVAL", "1.5"))
client = AsyncOpenAI()
app = FastAPI(title="JCC Vision Gateway", version="0.1.0")
origins = [x.strip() for x in os.environ.get("ALLOWED_ORIGINS", "*").split(",") if x.strip()]
app.add_middleware(CORSMiddleware, allow_origins=origins, allow_credentials=False, allow_methods=["GET","POST"], allow_headers=["*"])
subscribers: dict[str, set[WebSocket]] = defaultdict(set)
last_frame_at: dict[str, float] = {}
last_analysis_at: dict[str, float] = {}
last_fingerprint: dict[str, bytes] = {}

SYSTEM_PROMPT = """你是金铲铲之战国服对局画面解析器。只报告截图中有把握读出的信息，不得猜测看不清的数值或棋子。
返回单个 JSON 对象，不要 Markdown。字段：
{"stage":string|null,"level":number|null,"gold":number|null,"hp":number|null,"win_loss_streak":string|null,"shop":[{"name":string,"cost":number|null}],"board_units":[{"name":string,"star":number|null,"row":number|null,"column":number|null}],"bench_units":[{"name":string,"star":number|null}],"items_visible":[string],"augments_visible":[string],"traits_visible":[{"name":string,"count":number|null}],"opponent_clues":[string],"screen_type":string,"confidence":number,"uncertain_fields":[string],"notes":string,"suggested_actions":[string],"urgent_warning":string|null,"next_decision":string}
confidence 为 0 到 1。无法辨认的字段设 null 或空数组，并写入 uncertain_fields。建议必须基于画面中可见信息；不要猜测棋子身份、商店价格或羁绊档位。信息不足时明确写“需要更多信息”，不要编造购买/刷新指令。suggested_actions 给出最多 3 条谨慎建议。"""

def check_token(token: str | None):
    if not APP_TOKEN:
        raise HTTPException(503, "Server is not configured: set JCC_SESSION_TOKEN.")
    if token != APP_TOKEN:
        raise HTTPException(401, "Invalid session token.")

@app.get("/health")
async def health():
    return {"ok": True, "service": "jcc-vision-gateway", "model": MODEL, "token_configured": bool(APP_TOKEN)}

@app.post("/v1/frame")
async def analyze_frame(session_id: str = Form(...), frame: UploadFile = File(...), x_session_token: str | None = Header(default=None)):
    check_token(x_session_token)
    if not session_id or len(session_id) > 100:
        raise HTTPException(400, "Invalid session_id.")
    now = time.monotonic()
    if now - last_frame_at.get(session_id, 0) < MIN_FRAME_INTERVAL:
        raise HTTPException(429, "Frame rate limited.")
    raw = await frame.read()
    if len(raw) > MAX_FRAME_BYTES:
        raise HTTPException(413, "Frame too large.")
    if not frame.content_type or not frame.content_type.startswith("image/"):
        raise HTTPException(415, "Expected an image frame.")
    last_frame_at[session_id] = now
    try:
        thumb = Image.open(BytesIO(raw)).convert("L").resize((32, 32))
        fingerprint = thumb.tobytes()
    except Exception:
        raise HTTPException(415, "Unreadable image frame.")
    previous = last_fingerprint.get(session_id)
    if previous is not None and now - last_analysis_at.get(session_id, 0) < 8:
        difference = sum(abs(a - b) for a, b in zip(fingerprint, previous)) / len(fingerprint)
        if difference < 9:
            return {"type":"frame_skipped","session_id":session_id,"reason":"screen_unchanged"}
    mime = frame.content_type if frame.content_type in ("image/jpeg","image/png","image/webp") else "image/jpeg"
    data_url = "data:" + mime + ";base64," + base64.b64encode(raw).decode("ascii")
    try:
        response = await client.responses.create(
            model=MODEL,
            input=[{"role":"system","content":SYSTEM_PROMPT},
                   {"role":"user","content":[
                       {"type":"input_text","text":"解析这一帧金铲铲对局画面。只输出符合约定字段的 JSON。"},
                       {"type":"input_image","image_url":data_url,"detail":"high"}]}],
        )
        output_text = response.output_text.strip()
        fence = chr(96) * 3
        if output_text.startswith(fence):
            output_text = output_text.split("\n",1)[-1].rsplit(fence,1)[0].strip()
        parsed: dict[str, Any] = json.loads(output_text)
    except json.JSONDecodeError:
        parsed = {"parse_error": True, "raw_text": locals().get("output_text","")[:4000], "confidence": 0, "uncertain_fields":["all"]}
    except Exception as exc:
        raise HTTPException(502, "Vision provider error: " + type(exc).__name__) from exc
    last_fingerprint[session_id] = fingerprint
    last_analysis_at[session_id] = now
    event = {"type":"frame_analysis","session_id":session_id,"created_at":time.time(),"model":MODEL,"analysis":parsed}
    stale = []
    for ws in list(subscribers[session_id]):
        try:
            await ws.send_json(event)
        except Exception:
            stale.append(ws)
    for ws in stale:
        subscribers[session_id].discard(ws)
    return event

@app.websocket("/v1/live/{session_id}")
async def live_updates(websocket: WebSocket, session_id: str):
    await websocket.accept()
    try:
        auth = await websocket.receive_json()
        if not APP_TOKEN or auth.get("token") != APP_TOKEN:
            await websocket.close(code=4401, reason="Unauthorized")
            return
        subscribers[session_id].add(websocket)
        await websocket.send_json({"type":"connected","session_id":session_id})
        while True:
            await websocket.receive_text()
    except WebSocketDisconnect:
        pass
    finally:
        subscribers[session_id].discard(websocket)
