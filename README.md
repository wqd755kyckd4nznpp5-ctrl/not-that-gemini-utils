# not-that-gemini-utils

A terminal Gemini protocol browser built in Ruby with a fast, responsive TUI.


https://github.com/user-attachments/assets/e630acdc-34a2-41aa-896d-221fd4b4d76a

_Idea by Dani, code by Claude 🤖_

## Features

- **Incremental search** — find text as you type, jump between matches
- **Incremental link navigation** — type digits to narrow down and open links
- **Syntax highlighting** — code blocks with language-specific colors via Rouge
- **Vim keybindings** — familiar navigation throughout
- **Binary file support** — non-text responses opened via system handler

## Installation

```sh
git clone https://github.com/cb341/not-that-gemini
cd not-that-gemini
bundle install
```

## Usage

```sh
bin/gemini [url]
```

Opens the welcome page if no URL is given.

## Keybindings

| Key | Action |
|-----|--------|
| `j` / `k`, arrows | Scroll down / up |
| `d` / `u`, `ctrl+d` / `ctrl+u` | Page down / up |
| `g` / `G` | Top / bottom of page |
| `h`, backspace | Go back |
| `o` | Open URL bar |
| `/` | Search in page |
| `n` / `N` | Next / previous search match |
| `zz` | Center screen on current position |
| `r` | Reload |
| `1`-`9` | Incremental link navigation |
| `alt+1`-`9` | Jump directly to link |
| `q`, `ctrl+c` | Quit |

### Link Navigation

Typing a digit enters link navigation mode. Multiple links matching the prefix are highlighted; keep typing to narrow down.

```
Links: [1] [10] [11] [124]
  1       → highlights [1] [10] [11] [124]
  1, 2    → highlights [124]
  1, 2, 4 → opens link 124
  alt+1   → opens link 1 immediately
```
