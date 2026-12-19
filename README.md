# tos-patches

Small fixes for Atari TOS and compatible ROMs: patchers you run on your own
ROM image, with the source of every change and a test. No ROM images are
included; bring your own.

> **Use at your own risk.** These patches change the firmware of your machine.
> They are provided as is, with no warranty of any kind, not even that they
> work or that they won't leave a machine unbootable until it's reflashed.
> Keep a copy of your original ROM image or chips before applying anything.
> Each patch's README says how it was tested and on what.

| patch | for | fixes |
|---|---|---|
| [milan-fpu-fix](milan-fpu-fix/) | MilanTOS 20030309, 20060514 | `_FPU` cookie says 68040 on a Milan060 |

## Licence

GNU General Public License, version 2 or (at your option) any later version;
see [COPYING](COPYING). This covers only the patch code here, not the ROMs it
is applied to.
