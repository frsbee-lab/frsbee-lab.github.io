# FRSBEE Lab website

Source for the Forest & Rangeland Stewardship Bee Ecology & Entomology (FRSBEE) Lab website, built with [Quarto](https://quarto.org).
Every change saved to `main` rebuilds the site automatically (takes ~3–5 minutes) and publishes it to **https://frsbeelab.org**.

> Live at https://frsbeelab.org (molalab.org and frsbeelab.com redirect here).

You can do everything below in the browser on GitHub — no installs needed. Open a file, click the ✏️ pencil to edit, then **Commit changes**.

## Add yourself to the lab

1. Upload a photo to `images/people/` (**Add file → Upload files**), named like `jane-doe.jpg`.
2. Open `people/_TEMPLATE.qmd`, copy its contents, then in the `people/` folder choose **Add file → Create new file** and name it `jane-doe.qmd`.
3. Paste, fill in your name, role, study areas and the photo path, and write a short bio.
4. Commit. You'll appear in Table 1 on the homepage after the rebuild, and your profile page shows the same photo, role and study areas automatically.

Each person file has a `group:` (pi, staff, grad, undergrad, or collaborator) that decides which section of the Personnel page they appear in. Collaborators are listed on the Personnel page but not in the homepage's Table 1.

## Write a news post or field note

1. In `news/posts/`, choose **Add file → Create new file** and type a name like `2027-05-14-first-queens/index.qmd` (the slash makes the folder).
2. Paste in the contents of `news/posts/_TEMPLATE.qmd` and fill it in.
3. Upload photos into that same folder (or `images/news/`) and point `image:` at one.
4. The newest four posts show on the homepage.

## Change homepage text

| What | Where |
|---|---|
| "Currently" note (newest at the top; older ones go to the archive page) | `data/pages/currently.yml` |
| Fig. 1 photo and caption, recruiting stamp | `_variables.yml` |
| Abstract, key words, themes intro, contact info | `index.qmd` |
| Join / Outreach / First Bumble Bee Contest pages | `join.qmd`, `outreach.qmd`, `first-bumble-bee-contest.qmd` |
| Research page: theme headings and text (papers and figures fill in automatically) | `data/pages/research-themes.yml` |
| "Page not found" (404) specimen label | `404.qmd` |
| Species profiles (pilot, hidden at /bombus/) | `bombus/<species>/index.qmd` — edit freely. Figures are in the `_fig-*.md` files next to it, made by `python3 scripts/make_species_pages.py` from `data/species/` (that script never overwrites an existing page) |
| Link-preview card (what shows when the site is pasted into Slack, iMessage, etc.) | wording at the top of `R/make-og-card.R`; redraws itself |
| Personnel page sections, alumni list, lab photos | `people/index.qmd` |
| Colors, fonts, layout | `theme/textbook.scss` |


### What's in `data/`

| Folder | What's in it | Who edits it |
|---|---|---|
| `data/pages/` | Text for the site: `currently.yml` (homepage "Currently" notes), `research-themes.yml` (Research page sections) | You |
| `data/contest/` | `contest-winners.csv` (you add a row each spring); weather and iNaturalist files are written automatically | You + automatic |
| `data/publications/` | `publications.csv` (automatic from OpenAlex); `paper-topics.csv`, `topics.csv`, `lab-authors.csv`, `no-doi-papers.csv` (you; lets a paper without a DOI onto the list) | You + automatic |
| `data/downloads/` | PDFs people can download (one-pager, slides). Link to them as `/data/downloads/filename.pdf` | You |

Raw contest datasheets with exact locations should never go in this repo (Git is set to ignore them).

## Publications and the themes figures

- On the full publications page, up to 10 authors are listed per paper, and anyone named in `data/publications/lab-authors.csv` is shown in **bold**. Add lab members (current and former) there, one per row, as they appear on papers (e.g. `Jane A. Doe`).

- `data/publications/publications.csv` is refreshed from OpenAlex on every build (and every Monday) by `R/update-publications.R`. Literature Cited and `publications.qmd` read from it.
- Figs. 2 and 3 group papers by topic. Tags for existing papers are set by hand in `data/publications/paper-topics.csv`; new papers are tagged automatically using the keyword patterns in `data/publications/topics.csv`. To fix a paper's tags, add or edit its row in `paper-topics.csv`.

## First Bumble Bee Contest

- Winners live in `data/contest/contest-winners.csv` (one row per winner; `area` is `county` or `campus`; time, flower, behavior and an iNaturalist link are optional; the day's high temperature is filled in automatically by `R/update-weather.R`). Don't add exact coordinates — this repo is public. Add a row each spring and the winners table and Fig. 1 on the contest page update on the next build.
- The gray ticks in Fig. 1 are research-grade, wild *Bombus* observations posted to iNaturalist from Larimer County each spring (Jan–Apr), and the lavender dots are Easter daisy (*Townsendia hookeri*) sightings over the same window — change `flower_name` in `R/update-inat.R` to try another plant. `R/update-inat.R` refreshes them on every build (and every Monday) into `data/contest/inat-spring-bombus.csv`. Run it in RStudio to refresh your local copy.

## Preview locally (optional)

Install Quarto and R (with `knitr`, `rmarkdown`, `jsonlite`, `yaml`), then run `quarto preview` in this folder.
