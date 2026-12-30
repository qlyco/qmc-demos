# qmc-demos

Small programs to learn [qmc](https://github.com/qlyco/qmc). In qmc, `pkg install qlycoworks.com/qmc-demos` gets all of them. The code is then in `/usr/bin`, for example `edit /usr/bin/2d/main.lua`.

| Demo | |
|---|---|
| `hello` | Text and a blinking cursor |
| `2d` | A chicken rolls over an endless field, with sprites |
| `mode7` | The same place, with ground and billboards like on the SNES |
| `3d` | The same place, with meshes |
| `light` | A lamp lights turning boxes, each one from its own side |
| `raycaster` | A castle between hills, with one ray per column |
| `sound` | Music and sound effects |

After a change, run `pkg pack` on the package and then on this folder. qmc downloads the files from GitHub Pages.

## Credits

The graphics and the `.wav` sounds are by [Kenney](https://kenney.nl) (CC0).
`airship.mod` is "Airship" by Aureolus_Omicron, from [15 Melodic RPG Chiptunes](https://opengameart.org/content/15-melodic-rpg-chiptunes) (CC0), remade for 4 channels.
