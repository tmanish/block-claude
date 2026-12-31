.PHONY: test lint

lint:
	/bin/sh -n block-claude
	/bin/sh -n Claude-CDN.command
	/bin/sh -n tests/test.sh

test: lint
	/bin/sh tests/test.sh
