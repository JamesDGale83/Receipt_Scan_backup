import asyncio
from typing import Tuple, Dict, Any, Optional
from core.ports.queue_port import QueuePort

class AsyncioQueueAdapter(QueuePort):
    def __init__(self):
        self._queue = asyncio.Queue()
        self._results: Dict[str, Dict[str, Any]] = {}

    async def get_job(self) -> Tuple[Any, Any, str]:
        return await self._queue.get()

    async def put_job(self, job: Tuple[Any, Any, str]) -> None:
        await self._queue.put(job)

    def task_done(self) -> None:
        self._queue.task_done()

    def set_result(self, task_id: str, result: Dict[str, Any]) -> None:
        self._results[task_id] = result

    def get_result(self, task_id: str) -> Optional[Dict[str, Any]]:
        return self._results.get(task_id)
