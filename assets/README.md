# Assets

`assets/models/` holds third-party SketchUp models, such as trees downloaded
from 3D Warehouse. It is git-ignored: their licenses don't clearly allow
republishing the files, and they are large.

Designs refer to a model by file name and the name of the object inside it
(see `Parts.model`). If the file is missing, the design still builds and just
leaves that model out, so a fresh clone works without them.

To see what's inside a downloaded file, with a thumbnail of each object:

    bin/kv sketchup inspect path/to/file.skp

Models used now:

| File | Object | Used for | Source |
| --- | --- | --- | --- |
| `magnolia-trees.skp` | `Group#117` | Backyard tree, Render scenes | 3D Warehouse "Magnolia Trees" |
| `simpson-lus26.skp` | whole file | LUS26Z joist hangers (same shape) | Simpson Strong-Tie drawings |
| `simpson-luc26z.skp` | whole file | LUC26Z concealed-flange hangers | Simpson Strong-Tie drawings |
| `simpson-aba44z.skp` | whole file | Stand-in for ABA24-2Z beam bases (looks only; the report still lists ABA24-2Z) | Simpson Strong-Tie drawings |

Connector models are oriented by `faces:` in `lib/hardware.rb`. To work one
out, run `bin/kv sketchup inspect FILE` and look at `plates`: a hanger's
nailing flanges are the plate at one end of the file, and the joist runs away
from it. After a build, `bin/kv sketchup probe NAME` reports where each placed
part ended up.
