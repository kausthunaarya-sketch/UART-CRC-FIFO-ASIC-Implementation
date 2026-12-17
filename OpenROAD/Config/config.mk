export DESIGN_NAME = uart_crc_fifo_top
export PLATFORM = sky130hd

export VERILOG_FILES = $(sort $(wildcard ./designs/src/uart_crc_fifo/*.v))

export SDC_FILE = ./designs/sky130hd/uart_crc_fifo/constraint.sdc

export CORE_UTILIZATION = 30
export CORE_ASPECT_RATIO = 1
export CORE_MARGIN = 2
export PLACE_DENSITY = 0.70
