# Slave mode start

Regression for jtcores GitHub issue 1715 (Golden Axe, System 16B). In slave
mode a sample starts when /MD goes low while the chip is idle. CPU data writes
only fill the FIFO. The test CPU answers each DRQ with the next byte of a short
ADPCM stream and keeps answering with `FF` after the end marker, like the
Golden Axe sound CPU. It also writes `FF` while the chip is idle. None of these
writes may start a sample. Two samples are then played back to back by toggling
/MD only, without a reset in between. /MD low as reset ends is not a start.
The mode is latched when a sample starts: raising /MD during a sample must not
stop it, and /MD falling while the chip is busy must not queue another start.

Run from the jtcores root after sourcing `setprj.sh`:

```sh
simunit-all.sh --only jt7759
```
