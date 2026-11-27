`timescale 1ns/1ps
module robot_monitor_tb;
    reg clk=0, rst_n=0, ena=1;
    reg [7:0] ui_in=0, uio_in=0;
    wire [7:0] uo_out,uio_out,uio_oe;
    integer checks=0, pulses=0;
    integer m,p,s,ch,pol,e,n;
    reg expected;
    tt_um_guitarfan_robot_monitor dut(.*);
    always #50 clk=~clk;
    always @(posedge clk) begin
        #2;
        if (uo_out[1]) pulses=pulses+1;
        if (uio_oe !== 0 || uio_out !== 0) $fatal(1,"Unsafe unused pins");
    end
    task tick(input integer cycles);
        repeat(cycles) begin @(posedge clk); #1; end
    endtask
    task check(input reg ok,input string message);
        begin checks=checks+1; if (ok !== 1'b1) $fatal(1,"%s at %0t",message,$time); end
    endtask
    task reset;
        begin ui_in=0; uio_in=0; rst_n=0; ena=1; tick(5); rst_n=1; tick(5); end
    endtask
    task send_bits(input reg [15:0] word,input integer count);
        integer b;
        begin
            for(b=count-1;b>=0;b=b-1) begin
                ui_in[6]=word[b%16]; tick(4);
                ui_in[7]=1; tick(4); ui_in[7]=0; tick(4);
            end
        end
    endtask
    task commit;
        begin uio_in[0]=1; tick(4); uio_in[0]=0; tick(4); end
    endtask
    task configure(input reg [15:0] word);
        begin ui_in[4]=0; tick(4); send_bits(word,16); commit(); end
    endtask
    task disarm;
        begin ui_in[4]=0; tick(4); end
    endtask
    initial begin
        $dumpfile("../build/robot_monitor.vcd"); $dumpvars(0,robot_monitor_tb);
        reset();
        check(uo_out[2:0]==0,"Reset/disarmed outputs");
        ui_in[4]=1; tick(8); check(!uo_out[0],"Default config disabled");
        disarm();
        // Exhaustive 4-bit pattern, mask and input combinations.
        for(m=0;m<16;m=m+1) begin
            for(p=0;p<16;p=p+1) begin
                configure((p<<4)|m);
                for(s=0;s<16;s=s+1) begin
                    disarm(); ui_in[3:0]=s[3:0]; tick(4);
                    expected=((s&m)==(p&m));
                    check(uo_out[3]===expected,"Masked pattern");
                    check(uo_out[7:4]===s[3:0],"Synchronized input readback");
                    ui_in[4]=1; tick(5);
                    check(uo_out[0]===expected,"Pattern trigger");
                    check(uo_out[2]===!expected,"Armed output");
                    tick(2); check(!uo_out[1],"Pulse is one cycle");
                end
            end
        end
        // Rising and falling edge on each channel, with channel 3 qualifier.
        for(ch=0;ch<4;ch=ch+1) begin
            for(pol=0;pol<2;pol=pol+1) begin
                configure(16'h0100 | (ch<<10) | (pol<<12));
                ui_in[3:0]=pol ? (1<<ch) : 0; tick(4);
                ui_in[4]=1; tick(5); check(!uo_out[0],"No edge on arm");
                ui_in[ch]=!pol; tick(4); check(uo_out[0],"Selected edge triggered");
                ui_in[3:0]=0; tick(4); check(uo_out[0],"Trigger stays latched");
                ui_in[5]=1; tick(4); check(!uo_out[0],"Clear held suppresses trigger");
                ui_in[5]=0; tick(4); disarm();
            end
        end
        configure(16'h0198); // channel0 rising, require channel3 high
        ui_in[3:0]=0; ui_in[4]=1; tick(4);
        ui_in[0]=1; tick(4); check(!uo_out[0],"Unqualified edge ignored");
        ui_in[3:0]=8; tick(4); ui_in[0]=1; tick(4);
        check(uo_out[0],"Qualified edge accepted"); disarm();
        // Exact high-duration boundary for every timeout exponent.
        for(e=0;e<8;e=e+1) begin
            configure(16'h0200 | (e<<13)); ui_in[3:0]=0;
            ui_in[4]=1; tick(5); ui_in[0]=1; tick(2);
            check(uo_out[4],"High level synchronized");
            for(n=1;n<=(256<<e);n=n+1) begin
                tick(1);
                check(uo_out[0]===(n==(256<<e)),"Exact timeout boundary");
            end
            check(uo_out[1],"Timeout pulse asserted"); tick(1);
            check(!uo_out[1],"Timeout pulse cleared"); disarm();
        end
        configure(16'h0200); ui_in[3:0]=0; ui_in[4]=1; tick(4);
        ui_in[0]=1; tick(120); ui_in[0]=0; tick(4);
        ui_in[0]=1; tick(120); check(!uo_out[0],"Short high pulses do not accumulate");
        disarm();
        configure(16'h0300); ui_in[3:0]=15; ui_in[4]=1; tick(600);
        check(!uo_out[0],"Reserved mode disabled"); disarm();
        // Partial and oversized config frames must not enable pattern mode.
        send_bits(16'h0000,15); commit(); ui_in[4]=1; tick(5);
        check(!uo_out[0],"Partial config rejected"); disarm();
        send_bits(16'h0000,17); commit(); ui_in[4]=1; tick(5);
        check(!uo_out[0],"Oversized config rejected");
        send_bits(16'h0000,16); commit(); tick(5);
        check(!uo_out[0],"Config ignored while armed"); disarm();
        configure(16'h0000); ui_in[4]=1; tick(5); check(uo_out[0],"Valid config accepted");
        ena=0; tick(2); check(uo_out[2:0]==0,"Disable clears state");
        ena=1; tick(5); check(!uo_out[0],"Disable resets to disabled config");
        reset(); check(uo_out[2:0]==0,"Reset during use");
        $display("PASS: %0d checks; %0d trigger pulses",checks,pulses); $finish;
    end
    initial begin #100000000; $fatal(1,"Simulation watchdog expired"); end
endmodule
