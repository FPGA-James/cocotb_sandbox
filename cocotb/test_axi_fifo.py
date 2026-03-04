# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0
# Simple tests for an adder module
from __future__ import annotations

import itertools
import os
import logging
import random
import sys
from pathlib import Path

import cocotb
from cocotb.triggers import Timer
from cocotb_tools.runner import get_runner
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge
from cocotb.regression import TestFactory


from cocotbext.axi import AxiStreamFrame, AxiStreamBus, AxiStreamSource, AxiStreamSink, AxiStreamMonitor

@cocotb.test()
async def adder_basic_test(dut):
    """Test running"""
    await Timer(20, unit="ns")


@cocotb.test()
async def fifo_wr_randomised_test(dut):
    """Test for adding 2 random numbers multiple times"""
    await Timer(2, unit="ns")


def test_axi():
    """Simulate the adder example using the Python runner.
    This file can be run directly or via pytest discovery.
    """
    hdl_toplevel_lang = os.getenv("HDL_TOPLEVEL_LANG", "verilog")
    sim = os.getenv("SIM", "icarus")

    proj_path = Path(__file__).resolve().parent.parent
    # equivalent to setting the PYTHONPATH environment variable
    sys.path.append(str(proj_path / "model"))

    if hdl_toplevel_lang == "verilog":
        sources = [proj_path / "src" / "axi_fifo.sv"]
    else:
        sources = [proj_path / "src" / "axi_fifo.vhdl"]

    build_test_args = []
    if hdl_toplevel_lang == "vhdl" and sim == "xcelium":
        build_test_args = ["-v93"]

    parameters = {}
    parameters["ADDR_WIDTH"] = 4
    parameters["DATA_WIDTH"] = 32
    parameters["USER_ENABLE"] = 1
    parameters["USER_WIDTH"] = 8
    parameters["RAM_PIPELINE"] = 2
    
    extra_env = {f'PARAM_{k}': str(v) for k, v in parameters.items()}

    sim_build = os.path.join(tests_dir, "sim_build",
        request.node.name.replace('[', '-').replace(']', ''))

    # equivalent to setting the PYTHONPATH environment variable
    sys.path.append(str(proj_path / "tests"))

    runner = get_runner(sim)
    runner.build(
        sources=sources,
        hdl_toplevel="adder",
        always=True,
        defines={"SIM": 1},
        build_args=build_test_args,
    )
    runner.test(
        hdl_toplevel="axi_fifo", 
        test_module="test_axi_fifo",
        waves=true,
        parameters=parameters,
        test_args=build_test_args,
        sim_build=sim_build,
        extra_env=extra_env
    )


if __name__ == "__main__":
    test_axi()
