# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-12-17

### Changed
- The gem now negotiates `text/html` against `text/markdown` from the q-values of the `Accept` header, instead of relying on the format picked by Rails
- `text/markdown, */*` and `text/html, text/markdown` now get Markdown
- `text/markdown;q=0` now gets HTML

### Fixed
- An explicit `render` no longer fails with a 500 when `Accept` matches none of its templates (e.g. `image/png`): the HTML one is rendered
- Likewise for an explicit `render` reached through an extension it has no template for (`/page.json`, `/page.png`)
- `.txt` URLs no longer get a 406 or a 500 on pages without a text template: they get HTML

## [0.1.4] - 2026-12-17

### Fixed
- Only `text/html` responses are converted: a file (e.g. `send_data` of a picture) or a JSON response requested with `Accept: text/markdown` is no longer passed through the converter

### Added
- `Vary: Accept` on HTML pages and their Markdown version

## [0.1.3] - 2026-05-08

### Added
- `data-markdown-main` attribute to scope Markdown conversion to a specific element, ignoring the rest of the page (header, footer, etc.). Can be used alone, combined with `data-markdown-ignore`, or omitted to keep the default `<body>` behaviour

## [0.1.2] - 2026-05-08

### Added
- `data-markdown-ignore` boolean attribute to exclude any HTML element (and its children) from Markdown output

## [0.1.1] - 2026-04-30

### Fixed
- Register `.md` file extension with MIME type so URL-based format detection works (e.g. `/articles/1.md`)

## [0.1.0] - 2026-04-29

### Added
- Initial release
- Convert any Rails HTML view to Markdown on-the-fly via `format.markdown` in `respond_to` blocks
- `markdown_render` controller macro with `only:` / `except:` options
- Support for `Accept: text/markdown` header and `.md` URL suffix
- Rails 6.1+ and Ruby 3.0+ compatibility

[Unreleased]: https://github.com/paultursuru/mark-don/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/paultursuru/mark-don/compare/v0.1.4...v0.2.0
[0.1.4]: https://github.com/paultursuru/mark-don/compare/v0.1.3...v0.1.4
[0.1.3]: https://github.com/paultursuru/mark-don/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/paultursuru/mark-don/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/paultursuru/mark-don/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/paultursuru/mark-don/releases/tag/v0.1.0
