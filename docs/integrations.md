# Integraciones

> Volver al [README](../README.md)

AHS funciona con gestores de hooks de git y sistemas CI/CD existentes.

---

## Husky

Si usas [Husky](https://typicode.github.io/husky/), agrega AHS a tu hook pre-commit:

```bash
# .husky/pre-commit
ahs run || exit 1
```

---

## Framework pre-commit

Si usas el framework [pre-commit](https://pre-commit.com/):

```yaml
# .pre-commit-config.yaml
repos:
  - repo: local
    hooks:
      - id: ahs
        name: AutomationHub Shield
        entry: ahs run
        language: system
        pass_filenames: false
        stages: [commit]
```

---

## Lefthook

Si usas [Lefthook](https://github.com/evilmartians/lefthook):

```yaml
# lefthook.yml
pre-commit:
  commands:
    ahs:
      run: ahs run
```

---

## VS Code

Agrega a tu `.vscode/tasks.json`:

```json
{
  "version": "2.0.0",
  "tasks": [
    {
      "label": "AHS Review",
      "type": "shell",
      "command": "ahs run --no-cache",
      "group": "test",
      "problemMatcher": []
    }
  ]
}
```

---

## GitHub Actions

Usa AHS en tu pipeline de CI:

```yaml
# .github/workflows/code-review.yml
name: Code Review

on:
  pull_request:

jobs:
  review:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0  # Historial completo para modo PR

      - name: Install AHS
        run: |
          git clone https://github.com/Aroca89/roca_shield.git /tmp/ahs
          cd /tmp/ahs && ./install.sh

      - name: Run review
        env:
          AHS_PROVIDER: "claude"
        run: ahs run --ci
```

---

## Azure Pipelines

```yaml
# azure-pipelines.yml
trigger:
  - main

pool:
  vmImage: 'ubuntu-latest'

steps:
  - checkout: self
    fetchDepth: 0

  - script: |
      git clone https://github.com/Aroca89/roca_shield.git /tmp/ahs
      cd /tmp/ahs && ./install.sh
    displayName: 'Install AHS'

  - script: ahs run --ci
    displayName: 'Run Code Review'
    env:
      AHS_PROVIDER: claude
```
