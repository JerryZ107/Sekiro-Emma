from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase
from .combat_log import latest_session


class CombatLogTest(TestCase):
    def test_restart_and_rotation(self):
        with TemporaryDirectory() as folder:
            path = Path(folder) / 'EmmaCombat.csv'
            archive = path.with_name(path.name + '.1')
            header = b'# session 2026-12-29 23:00:00.000 pid=1 mode=debug\r\nus,thread,event,details\r\n'
            first = header + b'10,1,BREATH,stage=1\r\n'
            next_row = b'20,1,FRAME,id=3040\r\n'
            other = header.replace(b'pid=1', b'pid=2')
            path.touch()
            self.assertEqual(latest_session(path), b'')
            path.write_bytes(first)
            self.assertEqual(latest_session(path), first)
            archive.write_bytes(other + first)
            path.write_bytes(header + next_row)
            self.assertEqual(latest_session(path), first + next_row)
            path.write_bytes(other + next_row)
            self.assertEqual(latest_session(path), other + next_row)
            path.write_bytes(first + other + next_row)
            self.assertEqual(latest_session(path), other + next_row)
