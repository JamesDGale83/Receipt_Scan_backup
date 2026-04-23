from typing import Protocol, Tuple, Dict, Any, Optional

class QueuePort(Protocol):
    async def get_job(self) -> Tuple[Any, Any, str]:
        """Fetch the next job: (receipt_repo, rec_id, file_path)"""
        ...
        
    async def put_job(self, job: Tuple[Any, Any, str]) -> None:
        """Add a job: (receipt_repo, rec_id, file_path)"""
        ...

    def task_done(self) -> None:
        """Mark the last fetched job as complete."""
        ...
        
    def set_result(self, task_id: str, result: Dict[str, Any]) -> None:
        """Set the result state of a processed job."""
        ...
        
    def get_result(self, task_id: str) -> Optional[Dict[str, Any]]:
        """Get the result state of a processed job."""
        ...
