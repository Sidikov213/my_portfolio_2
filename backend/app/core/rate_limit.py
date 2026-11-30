import time
from collections import defaultdict, deque

from fastapi import HTTPException, Request, status


class LoginRateLimiter:
    """In-memory limit on failed admin logins per client IP.

    The API runs as a single uvicorn process behind nginx, so process memory is enough.
    """

    def __init__(self, max_failures: int = 10, window_seconds: int = 15 * 60) -> None:
        self.max_failures = max_failures
        self.window_seconds = window_seconds
        self._failures: dict[str, deque[float]] = defaultdict(deque)

    @staticmethod
    def client_key(request: Request) -> str:
        # uvicorn listens on 127.0.0.1 only, so X-Real-IP comes from our nginx.
        return request.headers.get("x-real-ip") or (request.client.host if request.client else "unknown")

    def _prune(self, key: str) -> deque[float]:
        attempts = self._failures[key]
        cutoff = time.monotonic() - self.window_seconds
        while attempts and attempts[0] < cutoff:
            attempts.popleft()
        if not attempts:
            self._failures.pop(key, None)
        return attempts

    def check(self, key: str) -> None:
        if len(self._prune(key)) >= self.max_failures:
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Too many failed login attempts. Try again later.",
            )

    def record_failure(self, key: str) -> None:
        self._failures[key].append(time.monotonic())

    def reset(self, key: str) -> None:
        self._failures.pop(key, None)


login_limiter = LoginRateLimiter()
