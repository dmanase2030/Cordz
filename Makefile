# Entry points; the real work is in scripts/. IPA defaults to first file in ipa/.
IPA ?= $(firstword $(wildcard ipa/*.ipa))

.PHONY: build release package checks
build:    ## tweak IPA into out/
	./scripts/pipeline.sh $(IPA)
release:  ## same, for CI
	./scripts/pipeline.sh $(IPA)
package:  ## plain .deb, no IPA needed (jailbreak install)
	./scripts/fetch-pluto.sh
	gmake -C tweak clean package
checks:   ## static checks (also run in CI on every push)
	python3 scripts/checks.py
