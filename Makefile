# Tang Nano 20K com o OSS CAD Suite. Antes: source ~/oss-cad-suite/environment
#
#   make         gera o bitstream (PROGRAM=nome escolhe sim/programs/nome.hex)
#   make prog    grava na SRAM (perde ao desligar)
#   make flash   grava na flash (permanece ao desligar)
#   make test    roda os testbenches
#   make lint    verifica o Verilog
#   make clean   apaga build/

PROGRAM ?= load_store

DEVICE := GW2AR-LV18QN88C8/I7
FAMILY := GW2A-18C
BOARD  := tangnano20k
CST    := constraints/tangnano20k.cst
SDC    := constraints/tangnano20k.sdc

RTL := rtl/top.v $(wildcard rtl/cpu/*.v rtl/memory/*.v)
HEX := sim/programs/$(PROGRAM).hex
OUT := build/$(PROGRAM)

.PHONY: all prog flash test lint clean
.SECONDARY:

all: $(OUT)/top.fs

# O techmap remove células $buf que o synth_gowin pode deixar e o nextpnr não aceita
$(OUT)/top.json: $(RTL) $(HEX)
	@mkdir -p $(@D)
	yosys -q -l $(OUT)/yosys.log -p 'read_verilog $(RTL); chparam -set INIT_FILE "$(HEX)" top; synth_gowin -top top; techmap t:$$buf; opt_clean; write_json $@; tee -o $(OUT)/stat.txt stat'

$(OUT)/top_pnr.json: $(OUT)/top.json $(CST) $(SDC)
	nextpnr-himbaechel -q -l $(OUT)/nextpnr.log --json $< --write $@ \
		--device $(DEVICE) --vopt family=$(FAMILY) --vopt cst=$(CST) --sdc $(SDC) --freq 27

$(OUT)/top.fs: $(OUT)/top_pnr.json
	gowin_pack -d $(FAMILY) -o $@ $<

prog: $(OUT)/top.fs
	openFPGALoader -b $(BOARD) $<

flash: $(OUT)/top.fs
	openFPGALoader -b $(BOARD) -f $<

test: test-tb_units test-tb_cpu test-tb_top

test-%: build/%/sim
	./$<

build/%/sim: sim/%.v $(RTL)
	@mkdir -p $(@D)
	verilator --binary --timing -Wno-fatal --top-module $* --Mdir build/$* -o sim $^

lint:
	verilator --lint-only -Wall -Wno-UNUSEDSIGNAL --top-module top $(RTL)

clean:
	rm -rf build
