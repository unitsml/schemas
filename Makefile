#!make
ifeq ($(OS),Windows_NT)
SHELL := cmd
else
SHELL := /bin/bash
endif

SCHEMA_VERSION := 1.0
CURR_SCHEMA := unitsml-v${SCHEMA_VERSION}

UNITSMLSRC := $(wildcard unitsml/*.xsd) unitsml/$(CURR_SCHEMA).xsd
UNITSMLLITESRC := $(wildcard unitsmllite/*.xsd)
UNITSMLDOC := $(patsubst unitsml/%.xsd,docs/unitsml/%/index.html,$(UNITSMLSRC))
UNITSMLLITEDOC := $(patsubst unitsmllite/%.xsd,docs/unitsmllite/%/index.html,$(UNITSMLLITESRC))
TOTALDOCS := $(UNITSMLDOC) $(UNITSMLLITEDOC)

XERCESURL := https://downloads.apache.org/xerces/j/binaries/Xerces-J-bin.2.12.2.tar.gz
XSDVIURL := https://github.com/metanorma/xsdvi/releases/download/v1.0/xsdvi-1.0.jar
XS3PURL := https://github.com/metanorma/xs3p/archive/refs/tags/v3.0.tar.gz

XERCESPATH := xsdvi/xercesImpl.jar
XSDVIPATH := xsdvi/xsdvi.jar
XS3PPATH := xsl/xs3p.xsl

# unitsdb release tag the schema templates are generated from
UNITSDB_TAG ?= v2.2.7

PREFIXES_PATH := https://raw.githubusercontent.com/unitsml/unitsdb/$(UNITSDB_TAG)/prefixes.yaml
UNITS_PATH := https://raw.githubusercontent.com/unitsml/unitsdb/$(UNITSDB_TAG)/units.yaml

all: unitsml/$(CURR_SCHEMA).xsd docs

docs: $(TOTALDOCS)

setup: $(XSDVIPATH) $(XERCESPATH) $(XS3PPATH)

.archive/Xerces-J-bin.2.12.2.tar.gz:
	mkdir -p $(dir $@)
	curl -sSL -o $@ $(XERCESURL)

.archive/xsdvi-1.0.jar:
	mkdir -p $(dir $@)
	curl -sSL -o $@ $(XSDVIURL)

.archive/xs3p.tar.gz:
	mkdir -p $(dir $@)
	curl -sSL -o $@ $(XS3PURL)

$(XSDVIPATH): .archive/xsdvi-1.0.jar
	mkdir -p $(dir $@)
	cp $< $@

$(XERCESPATH): .archive/Xerces-J-bin.2.12.2.tar.gz
	mkdir -p $(dir $@)
	tar -zxvf $< -C xsdvi --strip-components=1 xerces-2_12_2/xercesImpl.jar
	touch $@

$(XS3PPATH): .archive/xs3p.tar.gz
	mkdir -p $(dir $@)
	tar -zxvf $< -C xsl --strip-components=2 xs3p-3.0/xsl
	touch $@

docs/%/index.html: %.xsd $(XSDVIPATH) $(XERCESPATH) $(XS3PPATH)
	mkdir -p $(dir $@)diagrams; \
	java -jar $(XSDVIPATH) $(CURDIR)/$< \
		-rootNodeName all \
		-oneNodeOnly \
		-outputPath $(dir $@)diagrams; \
	xsltproc --nonet \
		--param title "'Units Markup language (UnitsML) Schema Documentation $(notdir $*)'" \
		--output $@ $(XS3PPATH) $<

templates/prefixes.xml:
	ruby templates/prefixes_yaml_parse.rb $(PREFIXES_PATH) > $@

templates/units.xml:
	ruby templates/units_yaml_parse.rb $(UNITS_PATH) > $@

unitsml/$(CURR_SCHEMA).xsd: templates/prefixes.xml templates/units.xml
	xsltproc --nonet --output $@ templates/xsdprocess.xsl templates/$(CURR_SCHEMA).template

# Regenerated documentation is committed through a pull request. This target
# only prints the manual steps: it never runs git add, commit or push.
gitupdate:
	@echo "Schema documentation generated under docs/."
	@echo "Review the diff, stage explicit paths, and open a pull request:"
	@echo "  git status --short docs"
	@echo "  git add docs/unitsml/<changed paths>"
	@echo "  git commit -m 'Regenerate schema documentation'"
	@echo "  git push -u origin <branch>"
	@echo "  gh pr create --base main --head <branch>"

clean:
	rm -rf doc xsl xsdvi

distclean: clean
	rm -rf .archive

.PHONY: all clean setup distclean docs gitupdate
