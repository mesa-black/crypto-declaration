.DEFAULT_GOAL := all
.PHONY: all

# The IETF tools in containers: kramdown-rfc turns the Markdown into the RFCXML
# the datatracker takes, xml2rfc renders it as text and HTML.
ENGINE ?= podman
DRAFT := draft-nadaud-crypto-declaration

all: ## Build the XML, text and HTML of the draft
	@$(ENGINE) run --rm -v "$(CURDIR):/w" -w /w docker.io/library/ruby:3.4-alpine \
		sh -c 'gem install -q --no-document kramdown-rfc:1.7.43 >/dev/null 2>&1 && kramdown-rfc $(DRAFT).md > $(DRAFT).xml'
	@$(ENGINE) run --rm -v "$(CURDIR):/w" -w /w docker.io/library/python:3.13-alpine \
		sh -c 'pip install -q xml2rfc==3.28.1 >/dev/null 2>&1 && xml2rfc --text --html $(DRAFT).xml'
