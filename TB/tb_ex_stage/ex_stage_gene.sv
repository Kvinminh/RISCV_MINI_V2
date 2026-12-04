// import ctrl_pkg::*;
// import isa_pkg::*;

// class ex_stage_gene;

//     mailbox #(ex_stage_txn) gen2drv;
//     int num_txn;
//     event done;

//     typedef enum logic [1:0] {
//         RT = 2'b00,
//         IT = 2'b01,
//         ST = 2'b10,
//         UT = 2'b11
//     } type_e;

//     function new(mailbox #(ex_stage_txn) gen2drv, int num_txn);
//         this.gen2drv = gen2drv;
//         this.num_txn = num_txn;
//     endfunction

//     function type_e pick_se_t();
//         int r;
//         r = $urandom_range(0, 99);
//         if      (r < 25) return RT;
//         else if (r < 50) return IT;
//         else if (r < 76) return ST;
//         else             return UT;
//     endfunction

//     function bit r_rt(ex_stage_txn t);
//         bit ok;
//         ok = (t.randomize() with {
//             src_a == RS1_EX;
//             src_b == RS2_EX;
//             reg_ex.ex_ctrl.alu_op == ALU_RTYPE;
//         }) == 1;
//         return ok;
//     endfunction

//     function bit r_it(ex_stage_txn t);
//         bit ok;
//         ok = (t.randomize() with {
//             src_a == RS1_EX;
//             src_b == IMM_EX;
//             reg_ex.ex_ctrl.alu_op == ALU_ITYPE;
//         }) == 1;
//         return ok;
//     endfunction

//     function bit r_st(ex_stage_txn t);
//         bit ok;
//         ok = (t.randomize() with {
//             src_a == RS1_EX;
//             src_b == IMM_EX;
//             reg_ex.ex_ctrl.alu_op == ALU_ADD_SUB;
//         }) == 1;
//         return ok;
//     endfunction

//     function bit r_ut(ex_stage_txn t);
//         bit ok;
//         ok = (t.randomize() with {
//             src_a == ZERO_EX;
//             src_b == IMM_EX;
//             reg_ex.ex_ctrl.alu_op == ALU_ADD_SUB;
//         }) == 1;
//         return ok;
//     endfunction

//     function bit gen_txn(type_e se_t, ex_stage_txn t);
//         bit ok;
//         case (se_t)
//             RT: ok = r_rt(t);
//             IT: ok = r_it(t);
//             ST: ok = r_st(t);
//             UT: ok = r_ut(t);
//         endcase
//         return ok;
//     endfunction

//     task kiemtra_ctrl();
//         bit f7;
//         for (alu_op_e i = ALU_ADD_SUB; i < ALU_ITYPE; i = i.next()) begin
//             for (int k = 0; k <= 7; k++) begin
//                 f3_e j = f3_e'(k);
//                 f7 = 1'($urandom_range(0, 1));
//                 fullcase_alu_ctrl(i, j, f7);
//             end
//         end
//         $display ("test full case của alu_ctrl rồi ");
//         $display ("hoàn thành VF-F02 ");
//     endtask

//     task fullcase_alu_ctrl(alu_op_e fc_op, f3_e fc_f3, logic fc_f7);
    
//         ex_stage_txn txn;
//         txn = new();
//         if ((txn.randomize() with {
//             reg_ex.ex_ctrl.alu_op == fc_op;
//             reg_ex.f3   == fc_f3;
//             reg_ex.f7_5 == fc_f7;
//         }) == 0) begin
//             //$error("randomize fail: op=%s f3=%s f7=%b", fc_op.name(), fc_f3.name(), fc_f7);
//             return;
//         end
        
//         gen2drv.put(txn);
//     endtask

//     task run();
//         ex_stage_txn txn;
//         type_e       a;
//         kiemtra_ctrl();
//         repeat (num_txn) begin
//             txn = new();
//             a   = pick_se_t();
//             if (!gen_txn(a, txn)) $fatal(1, "random fail");
//             gen2drv.put(txn);
//         end
//         -> done;
//     endtask
// endclass






























// import ctrl_pkg::*;
// import isa_pkg::*;

// class ex_stage_gene;

//     mailbox #(ex_stage_txn) gen2drv;
//     int num_txn;
//     event done;

//     // Thong ke
//     int n_fc_ok;        // so to hop full case sinh duoc
//     int n_fc_skip;      // so to hop full case bi bo qua
//     int n_rand_skip;    // so transaction random that bai sau nhieu lan thu

//     typedef enum logic [1:0] {
//         RT = 2'b00,
//         IT = 2'b01,
//         ST = 2'b10,
//         UT = 2'b11
//     } type_e;

//     localparam int MAX_RETRY = 5;

//     function new(mailbox #(ex_stage_txn) gen2drv, int num_txn);
//         this.gen2drv     = gen2drv;
//         this.num_txn     = num_txn;
//         this.n_fc_ok     = 0;
//         this.n_fc_skip   = 0;
//         this.n_rand_skip = 0;
//     endfunction

//     // ------------------------------------------------------------
//     // Chon loai transaction ngau nhien theo ti le
//     // ------------------------------------------------------------
//     function type_e pick_se_t();
//         int r;
//         r = $urandom_range(0, 99);
//         if      (r < 25) return RT;
//         else if (r < 50) return IT;
//         else if (r < 76) return ST;
//         else             return UT;
//     endfunction

//     // ------------------------------------------------------------
//     // Sinh transaction theo nhom lenh (chi randomize, khong put)
//     // Tra ve 1 neu thanh cong, 0 neu that bai
//     // ------------------------------------------------------------
//     function bit gen_txn(type_e se_t, ex_stage_txn t);
//         case (se_t)
//             RT: return (t.randomize() with {
//                     src_a == RS1_EX;
//                     src_b == RS2_EX;
//                     reg_ex.ex_ctrl.alu_op == ALU_RTYPE;
//                 }) == 1;
//             IT: return (t.randomize() with {
//                     src_a == RS1_EX;
//                     src_b == IMM_EX;
//                     reg_ex.ex_ctrl.alu_op == ALU_ITYPE;
//                 }) == 1;
//             ST: return (t.randomize() with {
//                     src_a == RS1_EX;
//                     src_b == IMM_EX;
//                     reg_ex.ex_ctrl.alu_op == ALU_ADD_SUB;
//                 }) == 1;
//             UT: return (t.randomize() with {
//                     src_a == ZERO_EX;
//                     src_b == IMM_EX;
//                     reg_ex.ex_ctrl.alu_op == ALU_ADD_SUB;
//                 }) == 1;
//             default: return 0;
//         endcase
//     endfunction

//     // ------------------------------------------------------------
//     // Sinh 1 transaction cho mot to hop (alu_op, f3, f7_5) cu the
//     // ok = 1: sinh duoc va da put vao mailbox
//     // ok = 0: to hop bi rang buoc loai bo (khong phai loi testbench)
//     // La task vi gen2drv.put la task (co the block)
//     // ------------------------------------------------------------
//     task fullcase_alu_ctrl(alu_op_e fc_op, f3_e fc_f3, logic fc_f7, output bit ok);
//         ex_stage_txn txn;

//         txn = new();
//         if (txn.randomize() with {
//                 reg_ex.ex_ctrl.alu_op == fc_op;
//                 reg_ex.f3   == fc_f3;
//                 reg_ex.f7_5 == fc_f7;
//             } == 0) begin
//             ok = 0;
//             return;
//         end

//         gen2drv.put(txn);
//         ok = 1;
//     endtask

//     // ------------------------------------------------------------
//     // Duyet full case cho alu_ctrl: moi alu_op x moi f3 x moi f7_5
//     // ------------------------------------------------------------
//     task kiemtra_ctrl();
//         alu_op_e op;
//         f3_e     f3v;
//         bit      ok;

//         n_fc_ok   = 0;
//         n_fc_skip = 0;

//         op = op.first();
//         forever begin
//             f3v = f3v.first();
//             forever begin
//                 for (int b = 0; b <= 1; b++) begin
//                     fullcase_alu_ctrl(op, f3v, b[0], ok);
//                     if (ok) n_fc_ok++;
//                     else    n_fc_skip++;
//                 end
//                 if (f3v == f3v.last()) break;
//                 f3v = f3v.next();
//             end
//             if (op == op.last()) break;
//             op = op.next();
//         end

//         $display("alu_ctrl full case: %0d to hop hop le, %0d to hop bi bo qua",
//                  n_fc_ok, n_fc_skip);
//         $display("hoan thanh VF-F02");
//     endtask

//     // ------------------------------------------------------------
//     // Chay: full case truoc, sau do random co rang buoc
//     // ------------------------------------------------------------
//     task run();
//         ex_stage_txn txn;
//         type_e       a;
//         bit          ok;

//         kiemtra_ctrl();

//         n_rand_skip = 0;
//         repeat (num_txn) begin
//             a  = pick_se_t();
//             ok = 0;
//             repeat (MAX_RETRY) begin
//                 txn = new();
//                 if (gen_txn(a, txn)) begin
//                     gen2drv.put(txn);
//                     ok = 1;
//                     break;
//                 end
//             end
//             if (!ok) n_rand_skip++;
//         end

//         $display("random: %0d txn gui di, %0d txn bo qua sau %0d lan thu",
//                  num_txn - n_rand_skip, n_rand_skip, MAX_RETRY);

//         -> done;
//     endtask

// endclass




























import alu_pkg::*;
class ex_stage_gene;

    mailbox #(ex_stage_txn) gen2drv;
    int num_txn;
    event done;

    function new(
                mailbox #(ex_stage_txn) gen2drv,
                int num_txn
    ); 
        this.gen2drv = gen2drv;
        this.num_txn = num_txn;
    endfunction

    task run();
        ex_stage_txn txn;
        repeat(num_txn) begin 
            txn = new();
            if (txn.randomize() == 1 ) gen2drv.put(txn);
            else $fatal(1, "randomization failed");
        end
        -> done;
        $display("xong generator");
    endtask
endclass



