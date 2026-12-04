# Images

Drag photos into these folders on GitHub (open the folder → **Add file → Upload files**).

| Folder | What goes here | Naming |
|---|---|---|
| `people/` | Headshots for Table 1 and profile pages. Square-ish, at least 300 × 300 px. | `first-last.jpg`, matching your `people/first-last.qmd` file |
| `news/` | Photos for news posts (you can also keep them inside the post's own folder). | anything, no spaces |
| `figures/` | Fig. 1 on the homepage and other site graphics. | anything, no spaces |

Photos straight off a phone or camera are fine: before each build, `R/resize-images.R` automatically shrinks anything over 1800 px or 700 KB, fixes rotation, and strips metadata (including GPS location). Use lowercase names with dashes, no spaces.
To change the homepage Fig. 1, upload the photo here and edit `fig1-image` in `_variables.yml`.
