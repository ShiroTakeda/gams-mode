TEXI_DIR    := doc
TEXI        := $(TEXI_DIR)/gams-mode.texi
INFO        := $(TEXI_DIR)/info/gams-mode.info
REFCARD_TEX := $(TEXI_DIR)/refcard-gams.tex
REFCARD_PDF := $(REFCARD_TEX:.tex=.pdf)
EMACS       ?= emacs

.PHONY: all info refcard test clean distclean

all: info

info: $(INFO)

refcard: $(REFCARD_PDF)

test:
	$(EMACS) -Q -batch -L . -l test/gams-mode-test.el -f ert-run-tests-batch-and-exit

# Convert a copy without CRs, because makeinfo joins words if the lines of the
# texi file end with CRLF.
$(INFO): $(TEXI)
	tmp=$$(mktemp -d) && \
	tr -d '\r' < $< > "$$tmp/$(notdir $<)" && \
	(cd "$$tmp" && makeinfo --no-split --output=$(notdir $@) $(notdir $<)) && \
	cp "$$tmp/$(notdir $@)" $@; \
	status=$$?; rm -rf "$$tmp"; exit $$status

$(REFCARD_PDF): $(REFCARD_TEX)
	latexmk -pdf -quiet -f -outdir=$(TEXI_DIR) $(REFCARD_TEX)

clean:
	rm -f $(INFO) \
	      $(TEXI_DIR)/gams-mode.aux \
	      $(TEXI_DIR)/gams-mode.cp \
	      $(TEXI_DIR)/gams-mode.fn \
	      $(TEXI_DIR)/gams-mode.ky \
	      $(TEXI_DIR)/gams-mode.log \
	      $(TEXI_DIR)/gams-mode.pg \
	      $(TEXI_DIR)/gams-mode.toc \
	      $(TEXI_DIR)/gams-mode.tp \
	      $(TEXI_DIR)/gams-mode.vr
	latexmk -C -outdir=$(TEXI_DIR) $(REFCARD_TEX) >/dev/null 2>&1 || true

distclean: clean
