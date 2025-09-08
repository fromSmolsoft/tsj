.POSIX:
.DELETE_ON_ERROR:

# Project configuration
PROGRAM_NAME := tsj
SCRIPT_SOURCE := tsj.sh
CONFIG_SOURCE := templates/tsj-default.json
CONFIG_TARGET := tsj.json
VERSION := 1.0.0

# Installation paths following GNU standards
PREFIX ?= /usr/local
BINDIR := $(PREFIX)/bin
SYSCONFDIR ?= /etc
XDG_ETC := $(SYSCONFDIR)/xdg/$(PROGRAM_NAME)
DESTDIR ?=

# System config directory - always /etc/xdg for packages (ignore XDG_CONFIG_DIRS)
SYSTEM_CONFIG_DIR := $(SYSCONFDIR)/xdg/$(PROGRAM_NAME)
USER_CONFIG_DIR := ~/.config/$(PROGRAM_NAME)

# Installation commands
INSTALL := install
INSTALL_PROGRAM := $(INSTALL) -m 755
INSTALL_DATA := $(INSTALL) -m 644

# Phony targets
.PHONY: all install uninstall update clean test help

# Default target
all: help

# Installation target - standard packaging approach
install: $(SCRIPT_SOURCE) $(CONFIG_SOURCE)
	@echo "Installing $(PROGRAM_NAME)..."
	
	# Install the executable script
	$(INSTALL) -d $(DESTDIR)$(BINDIR)
	$(INSTALL_PROGRAM) $(SCRIPT_SOURCE) $(DESTDIR)$(BINDIR)/$(PROGRAM_NAME)
	
	# Install default config to standard system location
	$(INSTALL) -d $(DESTDIR)$(XDG_ETC)
	$(INSTALL_DATA) $(CONFIG_SOURCE) $(DESTDIR)$(XDG_ETC)/$(CONFIG_TARGET)
	
	@echo "Installation complete!"
	@echo "Binary installed as: $(BINDIR)/$(PROGRAM_NAME)"
	@echo "Default config: $(SYSTEM_CONFIG_DIR)/$(CONFIG_TARGET)"
	@echo "Create user config at: $(USER_CONFIG_DIR)/$(CONFIG_TARGET) to override defaults"

# Standard uninstall
uninstall:
	@echo "Uninstalling $(PROGRAM_NAME)..."
	rm -f $(DESTDIR)$(BINDIR)/$(PROGRAM_NAME)
	rm -f $(DESTDIR)$(SYSTEM_CONFIG_DIR)/$(CONFIG_TARGET)
	-rmdir $(DESTDIR)$(SYSTEM_CONFIG_DIR) 2>/dev/null || true
	@echo "Uninstall complete. User configs preserved."

# Test installation
test:
	@echo "Testing $(PROGRAM_NAME) installation..."
	@if command -v $(PROGRAM_NAME) >/dev/null 2>&1; then \
		echo "✓ $(PROGRAM_NAME) is accessible in PATH"; \
	else \
		echo "✗ $(PROGRAM_NAME) not found in PATH"; \
		exit 1; \
	fi
	@if [ -f "$(SYSTEM_CONFIG_DIR)/$(CONFIG_TARGET)" ]; then \
		echo "✓ Default config found at $(SYSTEM_CONFIG_DIR)/$(CONFIG_TARGET)"; \
	else \
		echo "✗ Default config missing"; \
		exit 1; \
	fi

help:
	@echo "$(PROGRAM_NAME) v$(VERSION) - tmux session manager"
	@echo ""
	@echo "Installation paths:"
	@echo "  Binary:        $(BINDIR)/$(PROGRAM_NAME)"
	@echo "  System config: $(SYSTEM_CONFIG_DIR)/$(CONFIG_TARGET)"
	@echo "  User config:   $(USER_CONFIG_DIR)/$(CONFIG_TARGET)"
	@echo ""
	@echo "Usage examples:"
	@echo "  make install                    # Install to /usr/local"
	@echo "  make install PREFIX=/usr       # Install to /usr (for packages)"
	@echo "  make install DESTDIR=/tmp/pkg  # Staged install for packaging"
