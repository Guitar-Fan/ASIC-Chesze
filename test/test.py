import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer

@cocotb.test()
async def test_robot_monitor(dut):
    cocotb.start_soon(Clock(dut.clk, 100, unit="ns").start())
    ui = 0
    async def tick(n=1):
        for _ in range(n):
            await RisingEdge(dut.clk)
            await Timer(30, unit="ns")
    async def drive(bit, value):
        nonlocal ui
        ui = (ui & ~(1 << bit)) | (int(value) << bit)
        dut.ui_in.value = ui
        await tick(5)
    async def configure(word):
        await drive(4, 0)
        for b in range(15, -1, -1):
            await drive(6, (word >> b) & 1)
            await drive(7, 1)
            await drive(7, 0)
        dut.uio_in.value = 1
        await tick(5)
        dut.uio_in.value = 0
        await tick(5)
    def triggered():
        return int(dut.uo_out.value) & 1
    dut.ena.value = 1
    dut.rst_n.value = 0
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    await tick(8)
    dut.rst_n.value = 1
    await tick(8)
    assert int(dut.uio_oe.value) == 0
    await drive(4, 1)
    assert not triggered(), "Default mode must be disabled"
    await configure(0x009F)  # exact pattern 1001
    await drive(0, 1)
    await drive(4, 1)
    assert not triggered()
    await drive(3, 1)
    assert triggered()
    await drive(3, 0)
    assert triggered(), "Event must remain latched"
    await drive(5, 1)
    assert not triggered()
    await drive(5, 0)
    await configure(0x0198)  # MON0 rising, qualified by MON3
    await drive(0, 0)
    await drive(4, 1)
    await drive(0, 1)
    assert not triggered(), "Unqualified edge"
    await drive(0, 0)
    await drive(3, 1)
    await drive(0, 1)
    assert triggered(), "Qualified rising edge"
    await configure(0x1200)  # timeout, exponent0, MON0 (edge bit ignored)
    await drive(0, 0)
    await drive(4, 1)
    await drive(0, 1)
    await tick(240)
    assert not triggered(), "Timeout fired early"
    await tick(20)
    assert triggered(), "Timeout missing"
    dut.ena.value = 0
    await tick(5)
    assert int(dut.uo_out.value) & 7 == 0
    dut.ena.value = 1
    await tick(5)
    assert not triggered(), "Enable must restore disabled configuration"
