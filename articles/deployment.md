# Running STATS Studio on a server

On your own computer
[`statstudio::app()`](https://poduval.github.io/statstudio/reference/app.md)
needs no setup. If you host the app for other people (Shiny Server,
Posit Connect, shinyapps.io, a container), check the points below first.

**Contents:** [Where projects are saved](#where-projects-are-saved) ·
[Upload limit](#upload-limit) · [What a project file
contains](#what-a-project-file-contains) · [Checklist](#checklist)

## Where projects are saved

Projects are autosaved to one folder,
`tools::R_user_dir("statstudio", "data")` by default. The project list
on the home page shows **every** project in that folder, so on a shared
server all users would see each other’s projects and data.

Set the folder before the app starts:

``` r

# one private folder per deployment
options(statstudio.workspace = "/srv/statstudio/team-a")

# or turn autosave off (projects then live only in the browser session)
options(statstudio.workspace = FALSE)

statstudio::app()
```

For real multi-user separation run one app instance per user or team,
each with its own folder, or turn autosave off.

## Upload limit

Uploads are limited to 50 MB. Change the limit (in megabytes) before the
app starts:

``` r

options(statstudio.max_upload_mb = 200)
```

Large files also need memory: data are held in R for the length of the
session.

## What a project file contains

A saved `.ssproj` file is JSON. It holds the data, the type overrides,
the preparation steps, the chapters and your notes. It is read as data
and never run as code. It does contain your **full data set**, so treat
project files and the exported project folder (it holds the source
`.csv` and `data.RData`) with the same care as the data itself.

## Checklist

- Set `statstudio.workspace` (or `FALSE`) so users do not share a
  folder.
- Set `statstudio.max_upload_mb` to what your server can hold.
- Serve over HTTPS; the app has no sign-in of its own, so put it behind
  your platform’s authentication.
- Pin the R and package versions (`renv`) so the numbers do not change
  between runs.
