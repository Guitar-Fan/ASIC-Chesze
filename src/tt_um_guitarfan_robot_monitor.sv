// Four-channel robotics diagnostic trigger. Similar to a supervisor IC, such as TI TPS3851.
`default_nettype none
module tt_um_guitarfan_robot_monitor (
    input wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input wire ena,
    input wire clk,
    input wire rst_n
);
    // Hold external serial levels for at least four system clocks.
    (* async_reg = "true" *) reg [8:0] sync_meta, sync_level;
    reg cfg_clk_d, commit_d, selected_d;
    reg [15:0] shift_reg, config_reg;
    reg [4:0] shift_count;
    reg [15:0] timer_count;
    reg triggered, trigger_pulse;
    wire [3:0] signals = sync_level[3:0];
    wire arm = sync_level[4];
    wire clear_event = sync_level[5];
    wire cfg_data = sync_level[6];
    wire cfg_clk = sync_level[7];
    wire commit = sync_level[8];
    wire pattern_match = ((signals & config_reg[3:0]) ==
                          (config_reg[7:4] & config_reg[3:0]));
    wire selected = signals[config_reg[11:10]];
    wire selected_edge = config_reg[12] ? (selected_d & ~selected)
                                               : (~selected_d & selected);
    wire [15:0] time_limit = 16'd256 << config_reg[15:13];
    wire monitoring = ena & arm & ~triggered;
    reg event_now;
    // 00 pattern; 01 qualified edge; 10 qualified high duration; 11 disabled.
    always @* begin
        event_now = 1'b0;
        case (config_reg[9:8])
            2'd0: event_now = pattern_match;
            2'd1: event_now = pattern_match & selected_edge;
            2'd2: event_now = pattern_match & selected &
                                      (timer_count == time_limit - 16'd1);
            default: event_now = 1'b0;
        endcase
    end
    always @(posedge clk) begin
        if (!rst_n) begin
            sync_meta <= 9'd0;
            sync_level <= 9'd0;
        end else begin
            sync_meta <= {uio_in[0], ui_in};
            sync_level <= sync_meta;
        end
    end
    always @(posedge clk) begin
        if (!rst_n || !ena) begin
            cfg_clk_d <= 1'b0;
            commit_d <= 1'b0;
            selected_d <= 1'b0;
            shift_reg <= 16'd0;
            config_reg <= 16'h0300;
            shift_count <= 5'd0;
            timer_count <= 16'd0;
            triggered <= 1'b0;
            trigger_pulse <= 1'b0;
        end else begin
            cfg_clk_d <= cfg_clk;
            commit_d <= commit;
            selected_d <= selected;
            trigger_pulse <= 1'b0;
            // MSB first. A commit accepts exactly 16 clocks, only disarmed.
            if (!arm) begin
                if (cfg_clk && !cfg_clk_d) begin
                    shift_reg <= {shift_reg[14:0], cfg_data};
                    if (shift_count < 5'd17) shift_count <= shift_count + 5'd1;
                end
                if (commit && !commit_d) begin
                    if (shift_count == 5'd16 && !(cfg_clk && !cfg_clk_d))
                        config_reg <= shift_reg;
                    shift_count <= 5'd0;
                end
            end else begin
                shift_count <= 5'd0;
            end
            if (!arm || clear_event) begin
                triggered <= 1'b0;
                timer_count <= 16'd0;
            end else if (monitoring) begin
                if (config_reg[9:8] == 2'd2 && pattern_match && selected)
                    timer_count <= timer_count + 16'd1;
                else timer_count <= 16'd0;
                if (event_now) begin
                    triggered <= 1'b1;
                    trigger_pulse <= 1'b1;
                end
            end
        end
    end
    assign uo_out = {signals, pattern_match, monitoring, trigger_pulse, triggered};
    assign uio_out = 8'd0;
    assign uio_oe = 8'd0;
    wire unused = &{1'b0, uio_in[7:1]};
endmodule
`default_nettype wire
