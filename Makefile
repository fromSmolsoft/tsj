# default (no dry-run)
DRYRUN ?=

# where to deploy
PREFIX         := /

# generic install flags
INSTALL_FLAGS  := -D -m 0755
RSYNC_FLAGS := --archive --verbose --chmod=Du=rwx,Dg=rx,Do=rx,Fu=rw,Fg=r,Fo=r $(DRYRUN)

# all files under etc/, usr/, and systemd/
USR_FILES      := $(shell find usr -type f)

.PHONY: all deploy hooks scripts services clean

all: deploy

deploy: scripts

scripts:
	rsync $(RSYNC_FLAGS) tsj.sh $(PREFIX)/usr/local/bin/

clean:
	@echo "Nothing to clean—this only deploys files."
