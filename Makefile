PROJECT = erl_vix
REBAR ?= rebar3

.PHONY: all compile clean distclean test smoke shell check deps

all: compile

compile:
	$(REBAR) compile

deps:
	$(REBAR) get-deps

clean:
	$(REBAR) clean
	make -C c_src clean
	find c_src -type f -name "*.d" -delete

distclean: clean
	rm -rf _build rebar.lock erl_crash.dump

shell: compile
	$(REBAR) shell

test: compile
	$(REBAR) eunit

smoke: compile
	@erl -pa _build/default/lib/$(PROJECT)/ebin -noshell -eval ' \
		io:format("=== erl_vix test ===~n"), \
		io:format("libvips version: ~p~n", [erl_vix:version()]), \
		Ops = erl_vix:operation_list(), \
		io:format("operations: ~p~n", [length(Ops)]), \
		Suffixes = erl_vix_nif:nif_foreign_get_loader_suffixes(), \
		io:format("loader suffixes: ~p~n", [Suffixes]), \
		io:format("=== PASSED ===~n"), \
		halt(0). \
	'

check: compile
	@echo "Checking pkg-config for vips..."
	@pkg-config --modversion vips
	@echo "Checking NIF loads..."
	@erl -pa _build/default/lib/$(PROJECT)/ebin -noshell -eval ' \
		{V1,V2,V3} = erl_vix:version(), \
		io:format("erl_vix OK — libvips ~p.~p.~p~n", [V1,V2,V3]), \
		halt(0). \
	'
