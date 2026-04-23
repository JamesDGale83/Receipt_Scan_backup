from api.adapters.queue_adapter import AsyncioQueueAdapter

queue_adapter = AsyncioQueueAdapter()

def get_queue_adapter():
    return queue_adapter
