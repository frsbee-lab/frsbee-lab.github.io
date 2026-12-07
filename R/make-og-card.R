# Draws theme/og-card.png: the picture shown when someone pastes a link to the site
# (Slack, iMessage, email, Bluesky...). Runs automatically before each build and only
# redraws when the logo, the text below, or this script has changed.
# To change the wording, edit the lines below and push.

title    <- "THE FRSBEE LAB"
line1    <- "Forest & Rangeland Stewardship"
line2    <- "Bee Ecology & Entomology"
tagline  <- "Pollinator ecology at Colorado State University."
url      <- "frsbeelab.org"
pi_line  <- "PI: John M. Mola"
logo_file <- "theme/temporary-logo.png"

out <- "theme/og-card.png"
inputs <- c(logo_file, "R/make-og-card.R")
if (file.exists(out) && all(file.mtime(inputs) <= file.mtime(out))) quit(save = "no", status = 0)

# Make the bundled Courier Prime font visible to the image library
fdir <- path.expand("~/.local/share/fonts"); dir.create(fdir, recursive = TRUE, showWarnings = FALSE)
file.copy(list.files("theme/fonts", "\\.ttf$", full.names = TRUE), fdir, overwrite = TRUE)
invisible(system("fc-cache -f", ignore.stdout = TRUE, ignore.stderr = TRUE))
suppressMessages(library(magick))
ink <- "#222019"; W <- 1200; H <- 630
img <- image_blank(W, H, "#F4EAD5")
img <- image_draw(img)
cols <- c("#D9A23B", "#D2692A", "#A6402B", "#6F7A35", "#2F6F73")
for (i in seq_along(cols)) rect(0, (i - 1) * 14, W, (i - 1) * 14 + 14, col = cols[i], border = NA)
segments(380, 268, W - 80, 268, col = ink, lwd = 3)
segments(80, H - 92, W - 80, H - 92, col = ink, lwd = 2)
dev.off()
logo <- image_resize(image_read(logo_file), "250x250")
img <- image_composite(img, logo, offset = "+80+190")
txt <- function(im, s, x, y, size, face = "Regular", col = ink, gravity = "northwest")
  image_annotate(im, s, location = sprintf("+%d+%d", x, y), size = size, font = "Courier Prime", color = col, gravity = gravity,
                 weight = if (face == "Bold") 700 else 400, style = if (face == "Italic") "italic" else "normal")
img <- txt(img, title, 380, 178, 76, "Bold")
img <- txt(img, line1, 380, 290, 30)
img <- txt(img, line2, 380, 330, 30)
img <- txt(img, tagline, 380, 394, 24, "Italic", "#5A5446")
img <- txt(img, url, 80, H - 78, 34, "Bold")
img <- txt(img, pi_line, 80, H - 73, 28, gravity = "northeast")
image_write(img, out, format = "png")
message("Drew ", out)
