# mark-don

[![CI](https://github.com/paultursuru/mark-don/actions/workflows/ci.yml/badge.svg)](https://github.com/paultursuru/mark-don/actions/workflows/ci.yml)
[![Gem Version](https://badge.fury.io/rb/mark-don.svg)](https://badge.fury.io/rb/mark-don)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

Serve any Rails HTML view as Markdown, with no templates to write.

When a client asks for Markdown, with the `Accept` header or the `.md` extension, mark-don lets the action render its HTML view, converts the result, and returns it with `Content-Type: text/markdown`. You keep your `.html.erb` views as they are.

## Background

[This Evil Martians article](https://evilmartians.com/chronicles/how-to-make-your-website-visible-to-llms) on making Rails apps visible to LLMs inspired the gem, which automates the `.md` routes technique it describes.

## Installation

Add to your Gemfile:

```ruby
gem 'mark-don'
```

You don't need an initializer. A Railtie hooks the gem into Rails.

## Usage

Once the gem is installed, every action that renders HTML can also answer in Markdown:

```
GET /rooms/1.md
GET /rooms/1        # with Accept: text/markdown
```

The `.md` and `.markdown` extensions need a route that accepts a format suffix. Rails routes do by default, unless they set `format: false` or their path ends with `/`.

That leaves out the root route: `/.md` returns a 404. To give the home page a `.md` URL, add a route for it:

```ruby
root 'pages#home'
get 'index', to: 'pages#home', format: true   # /index.md
```

Only successful HTML responses are converted. Redirects stay as they are, and so do error pages.

### `format.markdown`

You can list `format.markdown` in a `respond_to` block to show that the action serves Markdown. The conversion works without it. A block passed to `format.markdown` is never called, because mark-don renders the HTML view. For an action that writes its own Markdown, exclude it with `markdown_render except:`.

```ruby
class RoomsController < ApplicationController
  def show
    @room = Room.find(params[:id])

    respond_to do |format|
      format.html
      format.markdown
    end
  end
end
```

### Limiting conversion to some actions

Pass `only:` or `except:` to `markdown_render`. The actions you leave out are not converted, and Rails picks their format as usual.

```ruby
class RoomsController < ApplicationController
  markdown_render only: :show
end

class ArticlesController < ApplicationController
  markdown_render except: :index
end
```

Without `only:` or `except:`, `markdown_render` changes nothing.

## Content negotiation

When the URL has no format, mark-don compares the q-values that the `Accept` header gives `text/html` and `text/markdown`. A q-value is the client's preference, from 0 to 1. For each type, the most precise entry wins (the type itself, then `text/*`, then `*/*`), and `q=0` means refused.

| `Accept` | Response |
|---|---|
| `text/markdown` | Markdown |
| `text/markdown, */*` | Markdown |
| `text/html, text/markdown` | Markdown (tie, and Markdown is named) |
| `text/html, text/markdown;q=0.5` | HTML |
| `*/*`, `text/*`, browsers, no header | HTML |
| `*/*, text/html;q=0.5` | Markdown (strictly higher q) |

- A format in the URL (`/page.md`, `/page.html`) wins over `Accept`.
- When neither HTML nor Markdown is acceptable (e.g. `Accept: image/png`), an explicit `render` falls back to the HTML template. `respond_to` blocks and implicit renders keep Rails' `406 Not Acceptable`.
- An explicit `render` also falls back to HTML for an extension it has no template for (`/page.json`, `/page.png`).
- `.txt` URLs are never refused: they get HTML, unless the action has a text template or a `format.text`.
- Files, JSON and other non-HTML responses are never converted.
- HTML pages and their Markdown version carry `Vary: Accept`.
- The `User-Agent` is never used to pick a format.
- `config.action_dispatch.ignore_accept_header = true` turns negotiation off.

## Output

The gem converts the HTML to GitHub Flavored Markdown with [reverse_markdown](https://github.com/xijo/reverse_markdown). By default it converts the content of `<body>` and discards the `<head>`. It removes `<script>`, `<style>`, `<meta>`, and `<link>` tags. It drops inline styles and unknown elements, and keeps their text.

**Input:**
```html
<h1>My Room</h1>
<p>This is a <strong>great</strong> room with a <a href="/view">nice view</a>.</p>
<ul>
  <li>WiFi included</li>
  <li>Breakfast at 8am</li>
</ul>
```

**Output:**
```markdown
# My Room

This is a **great** room with a [nice view](/view).

- WiFi included
- Breakfast at 8am
```

### Controlling what gets converted

Two HTML attributes control what gets converted. Use one or both.

`data-markdown-main` limits conversion to one element and its children, and ignores the rest (header, footer, sidebar). It works on any tag, not only `<main>`. If several elements have it, the first one wins.

`data-markdown-ignore` removes an element and its children from the output, wherever it is.

#### No attributes (default)

The gem converts the whole `<body>`:

```erb
<header>Always included</header>
<main><h1>Content</h1></main>
<footer>Also included</footer>
```

#### `data-markdown-main` only

The gem converts one element:

```erb
<header>Ignored</header>

<main data-markdown-main>
  <h1>My Room</h1>
  <p>Only this will appear in the Markdown response.</p>
</main>

<footer>Ignored</footer>
```

#### `data-markdown-ignore` only

The gem converts the whole body except the marked blocks:

```erb
<nav data-markdown-ignore>
  <%= link_to "Login", login_path %>
</nav>

<h1>My Room</h1>
<p>Visible content.</p>
```

#### Both combined

The gem converts the main element except the marked children:

```erb
<header>Ignored</header>

<main data-markdown-main>
  <h1>My Room</h1>
  <aside data-markdown-ignore>Related links</aside>
  <p>This appears, the aside does not.</p>
</main>

<footer>Ignored</footer>
```

## Telling agents where the Markdown is

Agents that send `Accept: text/markdown` get Markdown at the URL they already have. For the others, you can announce the `.md` URL in two places. mark-don adds neither.

A `<link>` tag in your layout's `<head>`, for readers that parse the HTML:

```erb
<link rel="alternate" type="text/markdown"
      href="<%= request.path == '/' ? '/index.md' : "#{request.path}.md" %>">
```

A `Link` response header, for readers that only look at headers:

```ruby
class ApplicationController < ActionController::Base
  before_action do
    page = request.path.delete_suffix('.md')
    path = ['/', '/index'].include?(page) ? '/index.md' : "#{page}.md"
    response.headers['Link'] = %(<#{path}>; rel="alternate"; type="text/markdown")
  end
end
```

Both examples rely on the `index` route above for the home page.

Don't add hidden "If you are an LLM" text to your pages. The [Evil Martians article](https://evilmartians.com/chronicles/how-to-make-your-website-visible-to-llms) recorded no visit through its own hidden hint in six months and removed it.

## Requirements

- Ruby >= 3.0
- Rails >= 6.1

## License

MIT
