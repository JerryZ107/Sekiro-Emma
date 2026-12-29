"""Read the latest Emma combat session, including its rotated portion."""
from mmap import ACCESS_READ, mmap


def _tail(path):
    with path.open('rb') as file:
        if not file.seek(0, 2):
            return b'', False
        with mmap(file.fileno(), 0, access=ACCESS_READ) as log:
            start = log.rfind(b'# session ')
            if start < 0:
                raise ValueError(f'Missing session header in {path}')
            return log[start:], start == 0


def latest_session(path):
    current, first = _tail(path)
    if not first:
        return current
    previous = path.with_name(path.name + '.1')
    if not previous.is_file():
        return current
    archive, _ = _tail(previous)
    # A rotation repeats both header lines. A restart has a different timestamp or PID.
    header, columns, rows = current.partition(b'us,thread,event,details\r\n')
    if columns and archive.startswith(header + columns):
        return archive + rows
    return current
