typedef enum logic [2:0] {
  IDLE			= 3'b000, // waits for cpu request for read or write request
  LOOKUP        = 3'b001, // goes to HIT if addr tag matches , if tags dont match -> miss
  HIT 			= 3'b010, // depending on read or write (the data is read and sent to CPU) or Data is updated and marked dirty in linefull then update tag
  MISS 			= 3'b011, // if tags do not match and old cache is clean then LINE_FILL/ if old cache is moditied go to writeback to sdave  
  LINE_FILL		= 3'b100
} cache_state_e;

typedef struct packed{
  bit [31:0] data;
  bit		 dirty;
  bit [3:0]  tag;	 
} cache_entry_t;

module cachecontroller #(
  	int cache_depth = 4
  )(
  input  bit [31:0] data_in,
  input  bit reset,
  input  bit clk,
  input  bit read,
  input  bit write,
  input  bit CPU_req,
  output bit [31:0] read_data_out
);
  // make the addr the first 4 bits
  bit [3:0] incoming_addr = data_in [3:0];
  cache_state_e state, next_state;
  cache_entry_t current_cache [cache_depth];
  bit [3:0] location;
  
  always_comb begin
    case(state)
      IDLE : begin
        if(CPU_req) begin
          next_state = LOOKUP;
        end else begin
          next_state = IDLE;
        end
      end 
      LOOKUP : begin
        for(int i =0; i < $size(current_cache); i++) begin
          if(current_cache[i].tag == incoming_addr) begin
          	next_state = HIT;
            location   = i;
            //dirty      = current_cache[i].dirty;
          end
          else begin
            next_state = MISS;
          end
        end
      end
      HIT :	begin
        if(read) begin
          read_data_out = current_cache[location].data;
          next_state = IDLE;
        end else if(write) begin
          current_cache[location].data = data_in;
          current_cache[location].dirty = 1;
          next_state = LINE_FILL;
        end else begin
          $error("ERROR: Read or Write was not declared");
          next_state = IDLE;
          $finish;
        end
      end
      MISS : begin
        if(read) begin
          $error("No Data Here");
        end else if(write) begin
          if($size(current_cache) == cache_depth) begin
          $error("Current_Cache is full");
        end else begin
          next_state = LINE_FILL;
        end
        end else  begin
          $error("Error: Read or Write was not declared");
        end
      end
      LINE_FILL : begin
        cache_entry_t new_entry;
        new_entry.data  = data_in;
        new_entry.tag   = incoming_addr;
        new_entry.dirty = 0;
        
        //current_cache.push_back(new_entry);
        next_state = IDLE;
      end    
    endcase
  end

  always_ff @(posedge clk or reset) begin
    state <= next_state;
    if(reset) begin
      state <= IDLE;
    end  
  end
endmodule

module tb;
  bit clk;
  bit reset;
  bit write;
  bit read;
  bit [31:0] data_in;
  bit CPU_req;
  bit [31:0] read_data_out;
  
  cachecontroller one (
    .clk(clk),
    .data_in(data_in),
    .reset(reset),
    .write(write),
    .read(read),
    .CPU_req(CPU_req),
    .read_data_out(read_data_out)
  );
   
  covergroup cg @(posedge clk);
    option.per_instance = 1;
    
    cp_cpu_en: coverpoint one.CPU_req{
      bins disabled = {0};
      bins enabled  = {1};
    }
    
    cp_rst_en: coverpoint one.reset{
	  bins disabled = {0};
      bins enabled  = {1};
    }
    
    cp_wr_en: coverpoint one.write{
      bins disabled = {0};
      bins enabled  = {1};
    }
    
    cp_rd_en: coverpoint one.read{
      bins disabled = {0};
      bins enabled  = {1};
    }
    
    cp_state : coverpoint one.state{
      bins idle      = {IDLE};
      bins lookup    = {LOOKUP};
      bins hit		 = {HIT};
      bins miss		 = {MISS};
      bins line_fill = {LINE_FILL};
      
      bins idle_to_lookup   = (IDLE      => LOOKUP);
      bins lookup_to_hit    = (LOOKUP    => HIT);
      bins lookup_to_miss   = (LOOKUP    => MISS);
      bins hit_to_idle		= (HIT       => IDLE);
      bins hit_to_linefill  = (HIT       => LINE_FILL);
      bins miss_to_linefill = (MISS      => LINE_FILL);
      bins linefill_to_idle = (LINE_FILL => IDLE);
      }  
    
    cross_rw : cross cp_wr_en, cp_rd_en {
      illegal_bins simultaneous_rw = binsof(cp_wr_en.enabled) && binsof(cp_rd_en.enabled);
    }
    
    cross_cpu : cross cp_rst_en, cp_cpu_en {
      ignore_bins sim_rst_cpu = binsof(cp_rst_en.enabled) && binsof(cp_cpu_en.disabled);
    }
  endgroup
  
    always #1 clk = ~clk;
  
  initial begin
    
    cg cg_inst = new();  
  
  	clk     = 0;
    reset   = 1;
    CPU_req = 0; // turns on cache	
    
  	data_in = 0;
  	write	= 0;
  	read	= 0;

    $display("starting...");
#1
    reset = 0;

    $monitor("Time: %d | State: %s | Next_State: %s  | CPU_reg: %d | write: %d | read: %d | read_out:%d", $time, one.state.name(), one.next_state.name(), CPU_req, write, read, read_data_out);
	#2    
	data_in = 32'd144;
    CPU_req = 1;
    write = 1;
  #50
      write = 0;
    read = 1;
  	data_in = 0;
    #20

$display("Instance Coverage = %0.2f%%", cg_inst.get_inst_coverage());
  $finish;
  end
endmodule

/*

starting...
Time:                    1 | State: IDLE | Next_State: IDLE  | CPU_reg: 0 | write: 0 | read: 0 | read_out:         0
Time:                    3 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                    5 | State: HIT | Next_State: LINE_FILL  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                    7 | State: LINE_FILL | Next_State: IDLE  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                    9 | State: IDLE | Next_State: LOOKUP  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   11 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   13 | State: HIT | Next_State: LINE_FILL  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   15 | State: LINE_FILL | Next_State: IDLE  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   17 | State: IDLE | Next_State: LOOKUP  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   19 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   21 | State: HIT | Next_State: LINE_FILL  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   23 | State: LINE_FILL | Next_State: IDLE  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   25 | State: IDLE | Next_State: LOOKUP  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   27 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   29 | State: HIT | Next_State: LINE_FILL  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   31 | State: LINE_FILL | Next_State: IDLE  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   33 | State: IDLE | Next_State: LOOKUP  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   35 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   37 | State: HIT | Next_State: LINE_FILL  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   39 | State: LINE_FILL | Next_State: IDLE  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   41 | State: IDLE | Next_State: LOOKUP  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   43 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   45 | State: HIT | Next_State: LINE_FILL  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   47 | State: LINE_FILL | Next_State: IDLE  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   49 | State: IDLE | Next_State: LOOKUP  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   51 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 1 | read: 0 | read_out:         0
Time:                   53 | State: HIT | Next_State: IDLE  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Time:                   55 | State: IDLE | Next_State: LOOKUP  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Time:                   57 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Time:                   59 | State: HIT | Next_State: IDLE  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Time:                   61 | State: IDLE | Next_State: LOOKUP  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Time:                   63 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Time:                   65 | State: HIT | Next_State: IDLE  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Time:                   67 | State: IDLE | Next_State: LOOKUP  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Time:                   69 | State: LOOKUP | Next_State: HIT  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Time:                   71 | State: HIT | Next_State: IDLE  | CPU_reg: 1 | write: 0 | read: 1 | read_out:       144
Instance Coverage = 84.52%




*/
