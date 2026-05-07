# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
npm run dev          # Vite dev server (port 1420, frontend only)
npm run tauri dev    # Full Tauri dev (frontend + Rust backend)
npm run tauri build  # Production build (installers for current platform)
npm run typecheck    # TypeScript type check
npm run build        # typecheck + vite build
npm run test         # All tests (Vitest)
npm run test:mocks   # Unit tests only (excludes real-LLM tests)
npm run test:llm     # Integration tests requiring real LLM calls
```

CI runs typecheck + vite build + cargo build on macOS/Ubuntu/Windows.

## Architecture

LLM Wiki is a Tauri (Rust + React) desktop app that ingests documents and transforms them into an interlinked knowledge base using LLMs.

### Three-Layer Data Model

A "project" is a folder on disk with this structure:
```
my-wiki/
├── purpose.md          # User-defined goals and research scope
├── schema.md           # Wiki structure rules, page types
├── raw/sources/        # Original documents (immutable)
├── wiki/               # LLM-generated pages (Obsidian-compatible vault)
│   ├── index.md        # Catalog of all pages
│   ├── log.md          # Operation history
│   ├── overview.md     # Auto-updated global summary
│   ├── entities/       # People, orgs, products
│   ├── concepts/       # Theories, methods, techniques
│   ├── sources/        # Source summaries
│   ├── queries/        # Saved chat answers
│   └── synthesis/      # Cross-source analysis
└── .llm-wiki/          # App config, chats, review items
```

### Core Pipelines (`src/lib/`)

**Ingest** (`ingest*.ts`): Two-step chain-of-thought — analysis step (extract entities/relationships) then generation step (write wiki pages). Results are SHA256-cached to skip unchanged files. Supports 3x auto-retry and survives app restart via a persistent queue (`activity-store`).

**Query/Chat** (`src/components/chat/`): Multi-phase retrieval — tokenized search (with CJK bigram support) + optional vector search (LanceDB) + graph expansion using a 4-signal relevance model (direct links, source overlap, Adamic-Adar, type affinity) → assembled context → LLM streaming response with citations.

**Review Queue** (`review-store.ts`, `sweep-reviews.ts`): Async human-in-the-loop; ingest generates flagged items with predefined action choices rather than auto-applying uncertain changes.

**Deep Research** (`web-search.ts`, `research-store.ts`): Multi-query web search via Tavily API, results auto-ingested.

**Lint** (`lint.ts`): Wiki health checks — broken links, orphaned pages, schema violations.

### Rust/Tauri Backend (`src-tauri/src/`)

IPC commands are organized in `commands/`:
- `fs.rs` — file I/O + document preprocessing (PDF via pdfium-render, DOCX via docx-rs, XLSX/ODS via calamine, PPTX)
- `vectorstore.rs` — embedded LanceDB for vector search (optional feature, off by default)
- `extract_images.rs` — multimodal image extraction from PDFs/Office with SHA256 dedup
- `claude_cli.rs` — spawns `claude` CLI subprocess for agentic features, streams stdout
- `project.rs` — project create/open with `.llm-wiki/project.json` metadata

`clip_server.rs` runs a local HTTP server on port 19827 for the Chrome extension to auto-ingest web clips.

### State Management

Zustand stores map 1:1 to major features:
- `wiki-store` — project, file tree, active view
- `chat-store` — conversations, messages, citations
- `activity-store` — ingest queue and progress
- `review-store` — human review items
- `research-store` — deep research tasks
- `update-store` — GitHub release checking

### Key Tech

| Concern | Library |
|---------|---------|
| UI components | shadcn/ui + Tailwind CSS v4 |
| Markdown editor | Milkdown (ProseMirror) |
| Graph visualization | sigma.js + graphology + ForceAtlas2 + Louvain |
| Vector DB | LanceDB (embedded Rust) |
| LLM providers | OpenAI, Anthropic, Google, Ollama, MiniMax, Custom |
| Markdown rendering | react-markdown + remark-gfm/math + rehype-katex |
| i18n | react-i18next (English + Chinese) |
| Testing | Vitest + fast-check (property-based) |

### Chrome Extension (`extension/`)

Manifest V3 extension using Mozilla Readability + Turndown (HTML→Markdown). Sends clips to the running app via the local HTTP API on port 19827.

### Path Handling

Cross-platform path normalization (backslash → forward slash) is critical throughout — always use the path utilities in `src/lib/` rather than string concatenation when building file paths.
