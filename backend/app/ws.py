import json
from dataclasses import dataclass, field

from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from jose import JWTError, jwt
from starlette.websockets import WebSocketState

from .config import settings
from .database import SessionLocal
from .models import User


router = APIRouter(tags=["realtime"])


@dataclass
class Connection:
    socket: WebSocket
    user_id: str | None = None
    role: str | None = None
    rooms: set[str] = field(default_factory=set)


class ConnectionManager:
    def __init__(self) -> None:
        self._connections: list[Connection] = []

    async def connect(self, socket: WebSocket) -> Connection:
        await socket.accept()
        connection = Connection(socket=socket)
        self._connections.append(connection)
        return connection

    def disconnect(self, connection: Connection) -> None:
        if connection in self._connections:
            self._connections.remove(connection)

    def authenticate(self, connection: Connection, token: str) -> bool:
        try:
            payload = jwt.decode(
                token,
                settings.jwt_secret,
                algorithms=[settings.jwt_algorithm],
            )
            user_id = payload.get("sub")
            if not user_id:
                return False
        except JWTError:
            return False

        with SessionLocal() as db:
            user = db.get(User, user_id)
            if user is None or not user.active:
                return False
            connection.user_id = user.id
            connection.role = user.role
        return True

    async def broadcast(
        self,
        event: dict,
        *,
        room: str | None = None,
        require_auth: bool = True,
    ) -> None:
        dead: list[Connection] = []
        for connection in self._connections:
            if require_auth and connection.user_id is None:
                continue
            if room is not None and room not in connection.rooms:
                continue
            if connection.socket.client_state != WebSocketState.CONNECTED:
                dead.append(connection)
                continue
            try:
                await connection.socket.send_json(event)
            except Exception:
                dead.append(connection)
        for connection in dead:
            self.disconnect(connection)

    async def send(self, connection: Connection, event: dict) -> None:
        await connection.socket.send_json(event)


manager = ConnectionManager()


@router.websocket("/ws/events")
async def event_stream(socket: WebSocket) -> None:
    connection = await manager.connect(socket)
    await manager.send(
        connection,
        {
            "type": "hello",
            "message": "Authenticate with {\"type\":\"auth\",\"token\":\"...\"}",
        },
    )
    try:
        while True:
            raw = await socket.receive_text()
            try:
                message = json.loads(raw)
            except json.JSONDecodeError:
                continue

            kind = message.get("type")
            if kind == "auth":
                token = str(message.get("token", ""))
                # The token is sent as the first frame, not in the URL, so it
                # does not appear in proxy or access logs.
                if manager.authenticate(connection, token):
                    await manager.send(
                        connection,
                        {"type": "ready", "user_id": connection.user_id},
                    )
                else:
                    await manager.send(
                        connection,
                        {"type": "error", "message": "Invalid token."},
                    )
                    await socket.close(code=4401)
                    break
            elif kind == "presence" and connection.user_id is not None:
                await manager.broadcast(
                    {
                        "type": "presence",
                        "user_id": connection.user_id,
                        "state": message.get("state", "online"),
                    }
                )
            elif kind == "join" and connection.user_id is not None:
                room = str(message.get("room", ""))
                if room:
                    connection.rooms.add(room)
            elif kind == "leave" and connection.user_id is not None:
                connection.rooms.discard(str(message.get("room", "")))
    except WebSocketDisconnect:
        manager.disconnect(connection)
    except Exception:
        manager.disconnect(connection)
        if socket.client_state == WebSocketState.CONNECTED:
            await socket.close()