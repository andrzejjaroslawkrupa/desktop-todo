# Desktop Todo

Markdown todo lists (`~/todo.md`, `~/housekeeping.md`, `~/nalewki.md`) shown and edited in three places:

| Part | Path | What it is |
|---|---|---|
| CLI | `todo.py` | `todo add/done N/rm N/clear/json`, `-l NAME` picks `~/NAME.md` |
| Plasma widget | `plasmoid/` | Plasma 6 applet `local.desktoptodo`, polls the file every 2 s |
| Web page | `todo-web.py`, `web/` | PWA on the Tailscale IP only (bind it to e.g. a Tailscale IP), systemd unit `todo-web.service` |
| Home Assistant | `ha/custom_components/desktop_todo` | to-do entities synced through the web API |

## File format

```markdown
# List title
## Section
- [ ] task
- [x] done task
- [ ] Aronia @10.10.2026+6w    ← start date + offset (w/t = weeks, d = days)
```

Dated items are coloured: grey before the date, green for 7 days after it, yellow the next 7, red after that,
and are displayed sorted by next-step date.

## Install

```bash
ln -s "$PWD/todo.py" ~/.local/bin/todo                 # CLI
kpackagetool6 -t Plasma/Applet -i plasmoid             # widget (-u to upgrade); ships its own todo.py
sudo ./install.sh                                      # web page service
```

The widget shows `~/todo.md` by default; pick another file per widget in its settings (`file` key).

Web page settings live in `~/.config/desktop-todo/web.json` (all optional):

```json
{
  "host": "100.64.0.10",
  "port": 8770,
  "allowed_hosts": ["myserver"],
  "lists": {"todo": "~/todo.md", "housekeeping": "~/housekeeping.md"},
  "dated": []
}
```

`allowed_hosts` are the names you open the page by (also matched as `<name>.<tailnet>.ts.net`).

HA: copy `ha/custom_components/desktop_todo` to `/config/custom_components/` and add to `configuration.yaml`:

```yaml
todo:
  - platform: desktop_todo
    url: http://<server>:8770
```

## Web API

`GET /api/lists` · `POST /api/<list>/<add|edit|toggle|delete|clear>` with header `X-Todo: 1` and a JSON body.
Toggle/delete/edit send `{line, text}` and get `409` if the line changed meanwhile.

## CI

GitHub Actions: ruff, unit tests (Python 3.11–3.14), manifest/QML/shell checks, and packaging
(`desktop-todo.plasmoid`, HA zip, web tarball as build artifacts; attached to a release when a `v*` tag is pushed).

Run tests locally: `python3 -m unittest discover -s tests`
