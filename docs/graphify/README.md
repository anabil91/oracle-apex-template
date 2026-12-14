# Graphify: a map of this repo

Graphify (Python package `graphifyy`) reads a repository once and builds a knowledge graph of it:
which files, concepts and rules are connected. An AI agent can then ask the graph a question instead of
opening dozens of files. This folder holds a graph of this repo, built on 14 Nov 2026.

## Look at it

| File | What it is |
|---|---|
| [graph.html](graph.html) | The interactive map. Open it in a browser, then zoom, drag and click nodes. It loads its drawing library from `unpkg.com`, so it needs internet access to that site. |
| [GRAPH_REPORT.md](GRAPH_REPORT.md) | The written report: most connected nodes, communities, surprising links, suggested questions. |

What it shows: `AGENTS.md` sits in the middle, connecting the agent rules, review rules, testing, deployment
and APEX areas. That is the point of this repo: one rule book that every tool and reviewer follows.

## Does it save tokens?

Measured on this repo with `graphify benchmark`:

| | Tokens |
|---|---|
| Build the graph (once; an AI reads the docs) | about 260,000 |
| Read every file in the repo | about 21,000 |
| Answer one question from the graph | about 1,600 |

- The benchmark reports 12.9x fewer tokens per question. That compares against reading the whole repo,
  which agents do not do, so the real saving is smaller.
- The build is the expensive part. It pays off on large repos that you ask many questions about.
  Code is parsed without AI, so code-heavy repos are much cheaper to build than doc-heavy ones.

## Limits for our Oracle work

- It does not parse PL/SQL packages (`.pks`, `.pkb`) or APEX pages (`.apx`). It reads `.sql` files only
  with its SQL add-on. Most of our code would be missing from the map.
- Building the graph needs an AI to read the docs (Claude, or Gemini with an API key). Check that the
  tool and the AI are approved before you install it at work.
- For Oracle code, two tools in this repo already answer "what uses what" without reading files:
  `uc-apx search`, `refs`, `deps` and `schema` for APEX apps, and the data dictionary
  (`user_dependencies`, PL/Scope) for PL/SQL.

## Commands, where it is allowed

```bash
uv tool install "graphifyy[sql]"     # or: pip install "graphifyy[sql]"   (needs Python)
```

In Claude Code, from the repo root:

```
/graphify .              build the graph (graphify-out/)
/graphify . --update     re-read only files that changed
/graphify query "how does a change get from a branch to production"
```

From the command line, once a graph exists:

```bash
graphify query "<question>"
graphify benchmark
graphify export html
```
