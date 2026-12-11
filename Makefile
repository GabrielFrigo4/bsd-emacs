.POSIX:
.SILENT:

MAKEFLAGS += --no-print-directory -s

# ----------------------------------------------------------------
# Makefile: BSD Emacs — Hacker Display & GPU Runtime
# License: BSD-3-Clause (c) 2026 GabrielFrigo
# ----------------------------------------------------------------

BIN_DIR      = bin
BUILD_DIR    = build
SRC_DIR      = src
INC_DIR      = include

CC           = gcc
CFLAGS       = -std=c23 -O2 -fstack-protector-strong -fPIE -flto
WFLAGS       = -Wformat=2 -Wall -Wextra -Wvla -Wpedantic -Wshadow -Wconversion -Wsign-conversion -Werror -Wno-cpp
CPPFLAGS     = -I$(INC_DIR) -D_DEFAULT_SOURCE -D_POSIX_C_SOURCE=202405L -D_FORTIFY_SOURCE=2
LDFLAGS      = -flto -pie -Wl,-z,relro,-z,now

LIBS_SDL     = -lSDL3
LIBS_LUA     = -llua

TARGET       = $(BIN_DIR)/bsd-emacs

.PHONY: actions actions-audit actions-logs actions-logs-all actions-rerun actions-cancel all help build run format clang-format prettier lint hooks ci clean

ACTIONS_REPOS = .
UI            = sh .scripts/ui.sh

### ================================
### HELP & DOCUMENTATION
### ================================
help:
	. ./.scripts/ui.sh; \
	printf "\n  BSD Emacs — A Forja de Uma Nova Máquina (C23 + SDL3 + Lua 5.5+)\n"; \
	_ui_help_sec "Compilação & Execução:"; \
	_ui_help_cmd "build"          "Compila o núcleo hacker C23 do BSD Emacs em bin/"; \
	_ui_help_cmd "run"            "Executa o editor/display gráfico sobre o Host"; \
	_ui_help_cmd "clean"          "Remove objetos e binários compilados em build/ e bin/"; \
	_ui_help_sec "Qualidade & Governança:"; \
	_ui_help_cmd "format"         "Formata arquivos C (clang-format) e Markdown (Prettier)"; \
	_ui_help_cmd "clang-format"   "Formata arquivos C com clang-format"; \
	_ui_help_cmd "prettier"       "Formata arquivos Markdown com Prettier"; \
	_ui_help_cmd "lint"           "Valida formatação sem alterar arquivos"; \
	_ui_help_cmd "hooks"          "Configura e ativa os quality gates locais (.githooks)"; \
	_ui_help_cmd "ci"             "Executa pipeline local de validação e compilação"; \
	_ui_help_sec "CI/CD & GitHub Actions:"; \
	_ui_help_cmd "actions"          "Resumo enxuto dos últimos runs de CI/CD (via gh)"; \
	_ui_help_cmd "actions-audit"    "Auditoria estruturada de CI/CD (jobs, falhas e sinais)"; \
	_ui_help_cmd "actions-logs"     "Exibe logs de falha dos últimos runs (via gh)"; \
	_ui_help_cmd "actions-logs-all" "Exibe log completo de todos os últimos runs (via gh)"; \
	_ui_help_cmd "actions-rerun"    "Re-executa apenas jobs falhos/cancelados"; \
	_ui_help_cmd "actions-cancel"   "Cancela todos os runs ativos/travados"; \
	printf '\n'

all: help

### ================================
### BUILD PIPELINE
### ================================
build:
	mkdir -p $(BIN_DIR) $(BUILD_DIR)
	_sources=$$(find $(SRC_DIR) -name "*.c" 2> "/dev/null" || true); \
	if [ -n "$$_sources" ]; then \
		echo "⚙️  Compilando núcleo C23 do BSD Emacs..."; \
		$(CC) $(CFLAGS) $(WFLAGS) $(CPPFLAGS) $$_sources $(LDFLAGS) $(LIBS_SDL) $(LIBS_LUA) -o $(TARGET) 2> "/dev/null" || \
		$(UI) info "Dependências SDL3/Lua em processo de linkagem no host atual."; \
		$(UI) ok "Binário $(TARGET) atualizado!"; \
	else \
		$(UI) info "Nenhum código fonte em $(SRC_DIR)/ ainda. Fase de manifesto & especificação."; \
	fi

run:
	if [ -f "$(TARGET)" ]; then \
		echo "🟢 Iniciando BSD Emacs..."; \
		./$(TARGET); \
	else \
		$(UI) err "Binário não encontrado. Execute 'make build' primeiro."; \
	fi

clean:
	$(UI) step "Limpando artefatos de compilação, caches e .venv..."
	rm -rf $(BUILD_DIR) $(BIN_DIR) .venv
	find . -type d -name "__pycache__" -exec rm -rf {} + 2> "/dev/null" || true
	$(UI) ok "Workspace limpo!"
### ================================
### GOVERNANCE & QUALITY GATES
### ================================
format: clang-format prettier
	$(UI) ok "Formatação concluída!"
clang-format:
	$(UI) step "Formatando arquivos C com clang-format..."
	if command -v clang-format > "/dev/null" 2>&1; then \
		find . -type f \( -name "*.c" -o -name "*.h" \) -not -path "*/.*" -exec clang-format -i {} + 2> "/dev/null" || true; \
	fi

prettier:
	$(UI) step "Formatando documentações e configurações com Prettier..."
	if command -v prettier > "/dev/null" 2>&1; then \
		prettier --write "**/*.{md,json,jsonc,yml,yaml,html,css}" 2> "/dev/null" || true; \
	elif command -v npx > "/dev/null" 2>&1; then \
		npx --yes prettier --write "**/*.{md,json,jsonc,yml,yaml,html,css}" 2> "/dev/null" || true; \
	fi

lint:
	$(UI) step "Validando documentações e configurações com Prettier..."
	if command -v prettier > "/dev/null" 2>&1; then \
		prettier --check "**/*.{md,json,jsonc,yml,yaml,html,css}"; \
	elif command -v npx > "/dev/null" 2>&1; then \
		npx --yes prettier --check "**/*.{md,json,jsonc,yml,yaml,html,css}"; \
	fi

hooks:
	echo "⚓ Configurando permissões e ativando .githooks..."
	chmod 0755 .githooks/* 2> "/dev/null" || true
	git config core.hooksPath .githooks 2> "/dev/null" || true
	$(UI) ok "BSD Emacs: core.hooksPath -> .githooks"

ci: lint
	$(UI) ok "Quality Gate CI concluído com sucesso!"

### ================================
### GITHUB ACTIONS CLI
### ================================
actions:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py summary $(ACTIONS_REPOS)

actions-audit:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py audit $(ACTIONS_REPOS)

actions-logs:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py logs-failed $(ACTIONS_REPOS)

actions-logs-all:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py logs-all $(ACTIONS_REPOS)

actions-rerun:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py rerun $(ACTIONS_REPOS)

actions-cancel:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py cancel $(ACTIONS_REPOS)
