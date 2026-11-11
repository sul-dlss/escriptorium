# escriptorium-local

A local [eScriptorium](https://gitlab.com/scripta/escriptorium) for trying out OCR
correction on Stanford Libraries material, starting with the Virtual Tribunals (STL)
ABBYY output.

This repo holds only our setup. eScriptorium itself is downloaded into `vendor/`
at the version pinned in `ESCRIPTORIUM_VERSION`, and is not committed.

## Setup

Needs Docker Desktop. The first start downloads about 9 GB of images.

```sh
./es setup     # clone eScriptorium into vendor/, create variables.env
```

Edit `variables.env` to set real values for `SECRET_KEY`, `POSTGRES_PASSWORD`,
`DJANGO_SU_PASSWORD` and `FLOWER_BASIC_AUTH`. `variables.env.example` shows the
format; never commit the real file.

```sh
./es pull --ignore-buildable
./es build nginx
./es up -d
```

The first start runs database migrations and takes about a minute. They also create
the admin account from `DJANGO_SU_NAME` and `DJANGO_SU_PASSWORD` in `variables.env`.
Then open <http://localhost:8090> and sign in with those. The Celery monitor (Flower) is at
<http://localhost:5555>.

The site and Flower listen on 127.0.0.1 only, on 8090 rather than eScriptorium's
usual 8080, which a local Airflow often uses. The compose project is named
`escriptorium-local`, so its database and media volumes are separate from any
earlier install that used the default name.

`./es` is `docker compose` with this repo's files, so any compose command works:
`./es ps`, `./es logs -f web`, `./es down`. `./es down -v` also deletes the database
and uploaded images.

## Apple Silicon

eScriptorium publishes `linux/amd64` images only. `compose.local.yml` runs the app
containers under Docker Desktop's Intel emulation, which is fine for correcting
pages but slow for Kraken segmentation, recognition and training. nginx is built
locally and runs natively.

Worker concurrency is turned down in `compose.env` to suit Docker Desktop's
default memory.

## Loading a VT object

VT folders hold per-page ABBYY ALTO (v3) and a whole-object PDF with the page
scans inside. There are no separate image files.

```sh
scripts/prepare-object.sh ~/Documents/data/vt/bc376yq3930
```

This writes `data/bc376yq3930/` with:

- `jp2/`: the scans extracted from the PDF without recompression
- `images/`: JPEG copies named `bc376yq3930_0001.jpg` and so on, to upload
- `alto.zip`: the ALTO pages, with each page's image reference changed from
  ABBYY's original `.tif` name to the matching `.jpg`

eScriptorium matches each ALTO page to an image by that filename, which is why it
has to change. The script stops if the PDF's image count doesn't match the ALTO
page count.

In eScriptorium:

1. Create a project and a document. Set the main script to Arabic and the reading
   direction to match the document.
2. Upload everything in `images/`.
3. Choose Import, then Transcriptions (XML), and upload `alto.zip`. Give it a
   transcription name such as `abbyy-frs14`.

## Layout

```
ESCRIPTORIUM_VERSION   pinned upstream tag
compose.local.yml      overrides on top of upstream docker-compose.yml
compose.env            worker concurrency
es                     docker compose wrapper
variables.env.example  settings template (copy to variables.env)
scripts/               data preparation
data/                  prepared objects (ignored)
vendor/escriptorium/   upstream checkout (ignored)
```
