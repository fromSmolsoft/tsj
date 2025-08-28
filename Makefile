.POSIX:
.DELETE_ON_ERROR:

# Project configuration
PROGRAM_NAME := tsj
SCRIPT_SOURCE := tsj.sh
CONFIG_SOURCE := config/tsj-default.json  # Development name
CONFIG_TARGET := tsj.json          # Installed name
VERSION := 1.0.0

# Alternative: if config is in subdirectory
# CONFIG_SOURCE := config/tsj-default.json

# Installation paths following GNU standards
PREFIX ?= /usr/local
BINDIR := $(PREFIX)/bin
SYSCONFDIR := /etc
DESTDIR ?=

# XDG Base Directory paths for config files
XDG_CONFIG_DIRS ?= /etc/xdg
DEFAULT_CONFIG_DIR := $(XDG_CONFIG_DIRS)/$(PROGRAM_NAME)
USER_CONFIG_DIR := ~/.config/$(PROGRAM_NAME)

# Installation commands
INSTALL := install
INSTALL_PROGRAM := $(INSTALL) -m 755
INSTALL_DATA := $(INSTALL) -m 644

# Phony targets
.PHONY: all install uninstall update clean test help

# Default target
all: help

# Installation target with file renaming
install: $(SCRIPT_SOURCE) $(CONFIG_SOURCE)
	@echo "Installing $(PROGRAM_NAME)..."
	
	# Install the executable script (rename from tsj.sh to tsj)
	$(INSTALL) -d $(DESTDIR)$(BINDIR)
	$(INSTALL_PROGRAM) $(SCRIPT_SOURCE) $(DESTDIR)$(BINDIR)/$(PROGRAM_NAME)
	
	# Install default config (rename from tsj-default.json to tsj.json)
	$(INSTALL) -d $(DESTDIR)$(DEFAULT_CONFIG_DIR)
	$(INSTALL_DATA) $(CONFIG_SOURCE) $(DESTDIR)$(DEFAULT_CONFIG_DIR)/$(CONFIG_TARGET)
	
	@echo "Installation complete!"
	@echo "Binary installed as: $(BINDIR)/$(PROGRAM_NAME)"
	@echo "Default config: $(DEFAULT_CONFIG_DIR)/$(CONFIG_TARGET)"
	@echo "Create user config at: $(USER_CONFIG_DIR)/$(CONFIG_TARGET) to override defaults"

# Update target (preserves user configs, updates system defaults)
update: uninstall-binary install-binary update-config
	@echo "Update complete! User configs preserved."

# Helper targets for granular operations
install-binary: $(SCRIPT_SOURCE)
	@echo "Installing binary..."
	$(INSTALL) -d $(DESTDIR)$(BINDIR)
	$(INSTALL_PROGRAM) $(SCRIPT_SOURCE) $(DESTDIR)$(BINDIR)/$(PROGRAM_NAME)

update-config: $(CONFIG_SOURCE)
	@echo "Updating system default config..."
	$(INSTALL) -d $(DESTDIR)$(DEFAULT_CONFIG_DIR)
	$(INSTALL_DATA) $(CONFIG_SOURCE) $(DESTDIR)$(DEFAULT_CONFIG_DIR)/$(CONFIG_TARGET)

uninstall-binary:
	@echo "Removing binary..."
	rm -f $(DESTDIR)$(BINDIR)/$(PROGRAM_NAME)

# Uninstall target
uninstall:
	@echo "Uninstalling $(PROGRAM_NAME)..."
	
	# Remove the binary
	rm -f $(DESTDIR)$(BINDIR)/$(PROGRAM_NAME)
	
	# Remove system default config (preserve user configs)
	rm -f $(DESTDIR)$(DEFAULT_CONFIG_DIR)/$(CONFIG_TARGET)
	-rmdir $(DESTDIR)$(DEFAULT_CONFIG_DIR) 2>/dev/null || true
	
	@echo "Uninstall complete."
	@echo "User configs at $(USER_CONFIG_DIR) preserved."

# Test installation
test:
	@echo "Testing $(PROGRAM_NAME) installation..."
	@if command -v $(PROGRAM_NAME) >/dev/null 2>&1; then \
		echo "✓ $(PROGRAM_NAME) is accessible in PATH"; \
	else \
		echo "✗ $(PROGRAM_NAME) not found in PATH"; \
		exit 1; \
	fi
	@if [ -f "$(DEFAULT_CONFIG_DIR)/$(CONFIG_TARGET)" ]; then \
		echo "✓ Default config found at $(DEFAULT_CONFIG_DIR)/$(CONFIG_TARGET)"; \
	else \
		echo "✗ Default config missing"; \
		exit 1; \
	fi
	@echo "✓ Installation test passed"

# Validation targets
validate-source:
	@echo "Validating source files..."
	@if [ ! -f "$(SCRIPT_SOURCE)" ]; then \
		echo "✗ Script source file missing: $(SCRIPT_SOURCE)"; \
		exit 1; \
	fi
	@if [ ! -f "$(CONFIG_SOURCE)" ]; then \
		echo "✗ Config source file missing: $(CONFIG_SOURCE)"; \
		exit 1; \
	fi
	@echo "✓ Source files validated"

# Clean target (for development)
clean:
	@echo "Nothing to clean (no build artifacts)"

# Help target
help:
	@echo "$(PROGRAM_NAME) v$(VERSION) - tmux session manager"
	@echo ""
	@echo "Source files:"
	@echo "  Script:        $(SCRIPT_SOURCE) -> $(PROGRAM_NAME)"
	@echo "  Config:        $(CONFIG_SOURCE) -> $(CONFIG_TARGET)"
	@echo ""
	@echo "Available targets:"
	@echo "  install        Install $(PROGRAM_NAME) system-wide"
	@echo "  uninstall      Remove $(PROGRAM_NAME) (preserves user configs)"
	@echo "  update         Update $(PROGRAM_NAME) (preserves user configs)"
	@echo "  test           Test installation"
	@echo "  validate-source Validate source files exist"
	@echo "  clean          Clean build artifacts"
	@echo "  help           Show this help"
	@echo ""
	@echo "Installation paths:"
	@echo "  Binary:        $(BINDIR)/$(PROGRAM_NAME)"
	@echo "  System config: $(DEFAULT_CONFIG_DIR)/$(CONFIG_TARGET)"
	@echo "  User config:   $(USER_CONFIG_DIR)/$(CONFIG_TARGET)"
