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
