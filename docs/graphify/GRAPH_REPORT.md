# Graph Report - oracle-apex-template  (2026-11-14)

## Corpus Check
- Corpus is ~42,687 words - fits in a single context window. You may not need a graph.

## Summary
- 315 nodes · 613 edges · 21 communities (16 shown, 5 thin omitted)
- Extraction: 85% EXTRACTED · 15% INFERRED · 0% AMBIGUOUS · INFERRED: 89 edges (avg confidence: 0.89)
- Token cost: 259,551 input · 0 output

## Community Hubs (Navigation)
- Page Editing Skills (uc-apx)
- CI/CD Pipeline Design
- Lint and Coding Standards
- Agent Safety Rules
- Authorization Skills
- Database Deployment Model
- Contributor Workflow and Setup
- Project Facts and Init
- Region Scaffolders
- Blocking Rules: Database
- Review Rules and Pull Requests
- utPLSQL Testing
- APEX Export and Import
- HR Tables and Indexes
- Split View Selection JS
- UX Catalog Guidelines
- Minified Split View JS
- Setup Check Script
- Customers Table

## God Nodes (most connected - your core abstractions)
1. `AGENTS.md repository guide for AI assistants and automated reviewer` - 27 edges
2. `Add Region or Item to Page Skill` - 14 edges
3. `Edit Shared Component Skill` - 13 edges
4. `Liquibase through SQLcl (lb update)` - 13 edges
5. `Getting Started Skill (uc-apx entry point)` - 12 edges
6. `Navigate App Skill` - 12 edges
7. `Validate After Edit Skill` - 12 edges
8. `Path A: uc-apx create region CLI` - 12 edges
9. `CI/CD design` - 12 edges
10. `Team workflow (no CI yet)` - 12 edges

## Surprising Connections (you probably didn't know these)
- `Workflow: review changes` --semantically_similar_to--> `pr-review.yml (automated code review with AGENTS.md rules)`  [INFERRED] [semantically similar]
  .agents/workflows/review-changes.md → .github/workflows/README.md
- `Planned GitHub workflows README` --semantically_similar_to--> `Pipeline overview (PR and merge-to-main flows)`  [INFERRED] [semantically similar]
  .github/workflows/README.md → README.md
- `Secrets and external effects rules` --conceptually_related_to--> `BLOCKING 4: Secrets committed`  [INFERRED]
  .agents/rules/agent-safety.md → AGENTS.md
- `Agent lessons` --conceptually_related_to--> `AGENTS.md repository guide for AI assistants and automated reviewer`  [INFERRED]
  docs/agent-lessons.md → AGENTS.md
- `Decision: utPLSQL tests mirror source layout` --semantically_similar_to--> `Test package convention (test_<package> mirrors packages/)`  [INFERRED] [semantically similar]
  README.md → .agents/workflows/write-and-run-unit-tests.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **uc-apx Read/Orientation Skills** — agents_skills_navigate_app_skill, agents_skills_investigate_component_skill, agents_skills_inspect_construct_schema_skill, agents_skills_analyze_db_dependencies_skill, agents_skills_audit_authorization_skill [INFERRED 0.85]
- **uc-apx Edit Skills Sharing the Mandatory Validate Gate** — agents_skills_create_page_skill, agents_skills_add_region_or_item_to_page_skill, agents_skills_edit_shared_component_skill, agents_skills_delete_component_skill, agents_skills_edit_authorization_skill, agents_skills_validate_after_edit_skill [EXTRACTED 1.00]
- **Modal Dialog Parent-Page Wiring Flow** — agents_skills_create_page_skill_modal_dialog_page, agents_skills_add_region_or_item_to_page_skill_create_button, agents_skills_add_region_or_item_to_page_skill_create_link_column, agents_skills_add_region_or_item_to_page_skill_create_dynamic_action_refresh_on_dialog_close [INFERRED 0.95]
- **Agent read-only on test/prod with ai_generate handoff** — agents_rules_agent_safety_test_prod_read_only, ai_generate_readme, agents_agent_contract, contributing_ai_coding_tools [INFERRED 0.85]
- **Database change flow (source file, changeset with rollback, tests, PR checklist)** — agents_workflows_database_change, contributing_database_changes, contributing_changeset_rules, readme_versioned_vs_repeatable, agents_liquibase, agents_workflows_write_and_run_unit_tests, github_pull_request_template_checklist [INFERRED 0.85]
- **APEX change flow (builder-first or file-first, validate, export/import)** — apex_readme_builder_first, apex_readme_file_first, agents_workflows_apex_export_and_edit, agents_uc_apx_skills, apex_readme_uc_apx_validate, scripts_export_export_apex, scripts_deploy_deploy [INFERRED 0.85]
- **Pull request pipeline stages** — ci_readme_static_checks, ci_readme_plsql_lint_stage, ci_readme_ephemeral_db, ci_readme_deploy_stage, ci_readme_unit_tests_stage, ci_readme_automated_review_stage, ci_readme_human_review [EXTRACTED 1.00]
- **Liquibase versioned + repeatable deployment model** — docs_adr_0002_deployment_model_liquibase_via_sqlcl, docs_adr_0002_deployment_model_versioned_changesets, docs_adr_0002_deployment_model_repeatable_changesets, database_readme_master_xml, database_readme_release_index_xml, database_readme_repeatable_xml, scripts_deploy_deploy [INFERRED 0.95]
- **Branch -> main -> dev -> test -> demo -> prod promotion flow** — docs_branching_and_release_trunk_based_model, docs_branching_and_release_squash_merge, docs_branching_and_release_environment_promotion, docs_team_workflow_deploying_without_ci, docs_team_workflow_releases, environments_readme_environment_list [INFERRED 0.85]

## Communities (21 total, 5 thin omitted)

### Community 0 - "Page Editing Skills (uc-apx)"
Cohesion: 0.06
Nodes (53): Add Region or Item to Page Skill, Cards Region Scaffold, uc-apx create button (redirect, cancel, submit, save, create, delete), uc-apx create dynamic-action refresh-on-dialog-close, uc-apx create link-column (row-level link on IR/CR column), uc-apx create page-item, uc-apx create validation / computation / branch / process plsql, Path B: Hand-Edit Playbook (locate, shape, find similar, edit, validate) (+45 more)

### Community 1 - "CI/CD Pipeline Design"
Cohesion: 0.07
Nodes (38): CI/CD design, Automated review stage, Branch protection on main, Deploy stage (deploy.sh ci), Ephemeral DB (gvenzl/oracle-free container), Human review (CODEOWNERS + branch protection), Main / release pipeline, Pull request pipeline (+30 more)

### Community 2 - "Lint and Coding Standards"
Cohesion: 0.10
Nodes (21): PL/SQL lint configuration, dbLinter / Trivadis PL/SQL Cop, exclusions.txt (lint path exclusions), Lint scope (database/** and tests/**), rules.json (errors vs warnings), Trivadis PL/SQL & SQL Coding Guidelines, PL/SQL lint stage, Automated code review (+13 more)

### Community 3 - "Agent Safety Rules"
Cohesion: 0.16
Nodes (11): Agent safety rules, Agent lessons log (docs/agent-lessons.md), Environments (dev, ci, test, prod), Saved SQLcl connection, scratch/ git-ignored temp space, uc-apx skills (.agents/skills), Workflow: edit or export APEX, ai_generate folder (agent-prepared SQL for human review) (+3 more)

### Community 4 - "Authorization Skills"
Cohesion: 0.16
Nodes (18): Audit Authorization Skill, uc-apx auth audit, uc-apx auth schemes, uc-apx auth usage, Unprotected Pages (no page-level authorization scheme), Unused Authorization Schemes (e.g. copy-of-...), Edit Authorization Skill, Authorization Scheme (shared-components/authorizations.apx) (+10 more)

### Community 5 - "Database Deployment Model"
Cohesion: 0.24
Nodes (13): Database source README, Database file layout & naming, changelog/master.xml (single entry point), Multiple schemas, releases/release_index.xml, Repeatable deployment (CREATE OR REPLACE code objects), repeatable.xml (runOnChange), Versioned deployment (tables, sequences, indexes, constraints) (+5 more)

### Community 6 - "Contributor Workflow and Setup"
Cohesion: 0.15
Nodes (10): environments/dev.env setup (SQLCL_CONNECTION, APEX_APPS, ...), CONTRIBUTING.md developer workflow, Planned GitHub workflows README, deploy.yml (deploy TEST, manual approval, deploy PROD), pr-review.yml (automated code review with AGENTS.md rules), pr-validate.yml (lint, Oracle Free container, utPLSQL, deploy, test), Oracle APEX Project Repository README, Pipeline overview (PR and merge-to-main flows) (+2 more)

### Community 7 - "Project Facts and Init"
Cohesion: 0.21
Nodes (12): AGENTS.md repository guide for AI assistants and automated reviewer, App 100 ux-pattern-catalog (sample, workspace DEMO), Liquibase via SQLcl lb, Oracle APEX 26.1+, Oracle Database 19c+/23ai, APP_OWNER schema, SQLcl 26.1+, Workflow: initialize a project (+4 more)

### Community 8 - "Region Scaffolders"
Cohesion: 0.27
Nodes (12): Classic Report Region Scaffold (SQL-only), Column-Spec Syntax (--column NAME[:TYPE[:LENGTH]]), uc-apx edit column (rewrite IG/CR/IR column in place), Faceted Search Region Scaffold (two regions in one atomic edit), Flexbox Container Layout Helper, Form Region Scaffold (CRUD items, buttons, processes), Interactive Grid Region Scaffold (table-backed editable / SQL read-only), Interactive Report Region Scaffold (SQL-only, columns mapped by name) (+4 more)

### Community 10 - "Review Rules and Pull Requests"
Cohesion: 0.24
Nodes (7): Review output format, Workflow: review changes, deployments/ folder (git-ignored, holds checksum salt), CODEOWNERS review, Pull requests (template, CI, CODEOWNERS), Pull request template, PR checklist (changeset + rollback, repeatable.xml, tests, no secrets, unlock pages)

### Community 11 - "utPLSQL Testing"
Cohesion: 0.39
Nodes (5): utPLSQL v3, Workflow: write and run utPLSQL tests, 80% line coverage target on changed code, test_customer_api reference test package, Test package convention (test_<package> mirrors packages/)

### Community 12 - "APEX Export and Import"
Cohesion: 0.36
Nodes (6): APEX applications README, APEX_APPS environment setting (app id to folder mapping), apex import into an environment, Builder first change path (Page Designer then export), APEX Working Copy, export_apex.sh script

### Community 13 - "HR Tables and Indexes"
Cohesion: 0.25
Nodes (4): employees_department_id_ix, employees_manager_id_ix, departments, employees

### Community 14 - "Split View Selection JS"
Cohesion: 0.52
Nodes (6): findMatchingRow(), getRows(), initialize(), reconcile(), selectRow(), setContentState()

### Community 16 - "Minified Split View JS"
Cohesion: 0.83
Nodes (3): n(), o(), r()

### Community 17 - "Setup Check Script"
Cohesion: 0.83
Nodes (3): fail(), ok(), check_setup.sh script

## Ambiguous Edges - Review These
- `Path B: Hand-Edit Playbook (locate, shape, find similar, edit, validate)` → `PL/SQL Processes Use type: executeCode (not plsqlCode)`  [AMBIGUOUS]
  .agents/skills/validate-after-edit/SKILL.md · relation: conceptually_related_to
- `Decision: APEX exported as split, readable YAML with original IDs` → `APEXlang (.apx) format`  [AMBIGUOUS]
  README.md · relation: conceptually_related_to

## Knowledge Gaps
- **20 isolated node(s):** `Apexlang Application (.apx files, application.apx)`, `Static Content Region Scaffold`, `uc-apx create page-item`, `External-Coupling Audit (local: false objects)`, `Unprotected Pages (no page-level authorization scheme)` (+15 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 42 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **5 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AGENTS.md repository guide for AI assistants and automated reviewer` connect `Project Facts and Init` to `CI/CD Pipeline Design`, `Lint and Coding Standards`, `Agent Safety Rules`, `Contributor Workflow and Setup`, `Blocking Rules: Database`, `Review Rules and Pull Requests`, `utPLSQL Testing`, `APEX Export and Import`, `Setup Check Script`?**
  _High betweenness centrality (0.195) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `AGENTS.md repository guide for AI assistants and automated reviewer` (e.g. with `Agent lessons` and `Coding standards`) actually correct?**
  _`AGENTS.md repository guide for AI assistants and automated reviewer` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Apexlang Application (.apx files, application.apx)`, `Static Content Region Scaffold`, `uc-apx create page-item` to the rest of the system?**
  _20 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Page Editing Skills (uc-apx)` be split into smaller, more focused modules?**
  _Cohesion score 0.06246799795186892 - nodes in this community are weakly interconnected._
- **Why does `Coding standards` connect `Lint and Coding Standards` to `Project Facts and Init`?**
  _High betweenness centrality (0.068) - this node is a cross-community bridge._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `Path B: Hand-Edit Playbook (locate, shape, find similar, edit, validate)` and `PL/SQL Processes Use type: executeCode (not plsqlCode)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **What is the exact relationship between `Decision: APEX exported as split, readable YAML with original IDs` and `APEXlang (.apx) format`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._