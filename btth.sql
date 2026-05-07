use session_11;
-- Phân tích
-- IN 
-- p_patient_id (INT): Mã bệnh nhân.
-- p_medicine_id (INT): Mã thuốc.
-- p_quantity (INT): Số lượng thuốc bác sĩ kê.
-- p_discount_code (VARCHAR): Mã giảm giá (có thể NULL).
-- OUT
-- p_message (VARCHAR): Thông báo trạng thái. 
-- Chọn tham số OUT cho thông báo vì giúp procedure chủ động gán kết quả cuối cùng và trả về 
-- cho ứng dụng gọi nó một cách ngắn gọn

-- Luồng xử lí
-- B1 : xử lí lỗi dữ liệu không hợp lệ
-- Kiểm tra xem số lượng kê đơn (p_quantity) có <= 0 hay không. 
-- Nếu có, chặn giao dịch để tránh lỗi "hack" tồn kho

-- B2:  Khai báo biến cục bộ 
-- v_current_stock (INT): Lưu số lượng tồn kho hiện tại lấy từ bảng Medicines.
-- v_price (DECIMAL): Lưu đơn giá gốc của thuốc lấy từ bảng Medicines.
-- v_final_amount (DECIMAL): Lưu số tiền cuối cùng sau khi đã nhân số lượng và áp mã giảm giá.

-- B3 Kiêm tra tồn kho 
-- So sánh p_quantity với v_current_stock. 
-- Nếu số lượng yêu cầu lớn hơn tồn kho 
-- -> Gán p_message = "Thất bại: Kho không đủ thuốc" và Dừng.

-- B4 Tính tiền 
-- Tính giá: v_final_amount = p_quantity * v_price.
-- Kiểm tra mã giảm giá 
-- Nếu p_discount_code là 'NV-RIKKEI', gán lại v_final_amount = v_final_amount * 0.5.
-- Mọi trường hợp khác giữ nguyên giá gốc

delimiter //
create procedure ProcessPrescription (
	IN p_patient_id INT,
    IN p_medicine_id INT,
    IN p_quantity INT,
    IN p_discount_code VARCHAR(50),
    OUT p_message VARCHAR(255)
)
begin 
	declare  v_price decimal(18,2);
    declare v_stock INT;
    declare v_total decimal(18,2);
    declare v_final_amount decimal(18,2);
    -- Lấy giá tiền và số lượng tồn khi
    select price , stock into v_price, v_stock
    from medicines 
    where medicine_id = p_medicine_id;
    
    -- Kiêm tra tồn kho
     if p_quantity > v_stock then 
		set p_message = 'Thất bại : Kho không đủ thuốc';
	else 
		-- update kho thuốc
        update medicines
        set stock = stock - p_quantity;
        -- Tính tiền gốc
        set v_total=  p_quantity * v_price;
        -- Áp mã giảm giá
        if p_discount_code = 'NV-RIKKEI' then 
			set v_final_amount= v_total*0.5;
		else 
			set v_final_amount= v_total;
            end if;
            -- update công nợ
		update patient_invoices
        set total_due = total_due + v_final_amount;
        set p_message = 'Thành công: Đã xử lý đơn thuốc';
	end if;
end;//
set sql_safe_updates =0;
CALL ProcessPrescription(1, 1, 2, NULL, @msg);
SELECT @msg;

CALL ProcessPrescription(1, 1, 4, 'NV-RIKKEI', @msg);
SELECT @msg;
