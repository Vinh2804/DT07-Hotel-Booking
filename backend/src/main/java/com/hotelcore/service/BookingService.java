package com.hotelcore.service;

import com.hotelcore.dto.BookingDto;
import com.hotelcore.dto.ChangeDatesRequest;
import com.hotelcore.dto.ChangeDatesResponse;
import com.hotelcore.dto.CreateBookingRequest;
import com.hotelcore.exception.ApiException;
import com.hotelcore.model.Customer;
import com.hotelcore.model.Payment;
import com.hotelcore.model.Refund;
import com.hotelcore.model.Reservation;
import com.hotelcore.model.ReservationRoom;
import com.hotelcore.model.Room;
import com.hotelcore.model.RoomAssignment;
import com.hotelcore.model.RoomType;
import com.hotelcore.repository.CustomerRepository;
import com.hotelcore.repository.EmployeeRepository;
import com.hotelcore.repository.PaymentRepository;
import com.hotelcore.repository.RefundRepository;
import com.hotelcore.repository.ReservationRepository;
import com.hotelcore.repository.ReservationRoomRepository;
import com.hotelcore.repository.RoomAssignmentRepository;
import com.hotelcore.repository.RoomRepository;
import com.hotelcore.security.Session;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Nghiệp vụ ghi dữ liệu bằng JPA/Hibernate: đặt phòng, hủy, xác nhận, nhận phòng, trả phòng, thu tiền, đổi trạng thái phòng.
 * Chống đặt trùng phòng do Exclusion Constraint trong PostgreSQL (BR21); ứng dụng chuyển lỗi thành HTTP 409.
 */
@Service
public class BookingService {

    private final CustomerRepository customerRepository;
    private final EmployeeRepository employeeRepository;
    private final RoomRepository roomRepository;
    private final ReservationRepository reservationRepository;
    private final ReservationRoomRepository reservationRoomRepository;
    private final RoomAssignmentRepository roomAssignmentRepository;
    private final PaymentRepository paymentRepository;
    private final RefundRepository refundRepository;
    private final PricingService pricingService;
    private final QueryService queryService;
    private final JdbcTemplate jdbc;
    private final boolean allowEarlyCheckin;

    public BookingService(CustomerRepository customerRepository, EmployeeRepository employeeRepository,
                          RoomRepository roomRepository, ReservationRepository reservationRepository,
                          ReservationRoomRepository reservationRoomRepository,
                          RoomAssignmentRepository roomAssignmentRepository, PaymentRepository paymentRepository,
                          RefundRepository refundRepository, PricingService pricingService, QueryService queryService,
                          JdbcTemplate jdbc,
                          @Value("${app.booking.allow-early-checkin:true}") boolean allowEarlyCheckin) {
        this.customerRepository = customerRepository;
        this.employeeRepository = employeeRepository;
        this.roomRepository = roomRepository;
        this.reservationRepository = reservationRepository;
        this.reservationRoomRepository = reservationRoomRepository;
        this.roomAssignmentRepository = roomAssignmentRepository;
        this.paymentRepository = paymentRepository;
        this.refundRepository = refundRepository;
        this.pricingService = pricingService;
        this.queryService = queryService;
        this.jdbc = jdbc;
        this.allowEarlyCheckin = allowEarlyCheckin;
    }

    // ------------------------------------------------------------------ ĐẶT PHÒNG
    @Transactional
    public BookingDto create(Session session, CreateBookingRequest req) {
        if (!req.checkout().isAfter(req.checkin())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_DATES", "Ngày trả phải sau ngày nhận (tối thiểu 1 đêm)");
        }
        if (req.checkin().isBefore(LocalDate.now())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "CHECKIN_IN_PAST", "Ngày nhận phòng không được ở quá khứ");
        }
        Long customerId = session.isCustomer() ? session.customerId() : req.customerId();
        if (customerId == null) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "CUSTOMER_REQUIRED", "Cần chọn khách hàng cho phiếu đặt");
        }
        Customer customer = customerRepository.findById(customerId).orElseThrow(() ->
                new ApiException(HttpStatus.NOT_FOUND, "CUSTOMER_NOT_FOUND", "Không tìm thấy khách hàng " + customerId));
        Room room = roomRepository.findById(req.roomId()).orElseThrow(() ->
                new ApiException(HttpStatus.NOT_FOUND, "ROOM_NOT_FOUND", "Không tìm thấy phòng " + req.roomId()));
        if (!"ACTIVE".equals(room.getRoomStatus())) {
            throw new ApiException(HttpStatus.CONFLICT, "ROOM_NOT_AVAILABLE", "Phòng đang bảo trì hoặc ngừng hoạt động");
        }
        RoomType type = room.getRoomType();
        if (req.guests() > type.getCapacity()) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "GUESTS_EXCEED_CAPACITY",
                    "Loại phòng " + type.getTypeName() + " chứa tối đa " + type.getCapacity() + " khách");
        }
        BigDecimal nightly = pricingService.averageNightly(type.getRoomTypeId(), type.getBasePrice(), req.checkin(), req.checkout());

        Reservation reservation = new Reservation();
        reservation.setHotel(room.getHotel());
        reservation.setCustomer(customer);
        if (session.isStaff() && session.employeeId() != null) {
            reservation.setEmployee(employeeRepository.getReferenceById(session.employeeId()));
        }
        reservation.setReservationCode("DP" + shortId());
        reservation.setBookingType("INDIVIDUAL");
        reservation.setExpectedCheckin(req.checkin());
        reservation.setExpectedCheckout(req.checkout());
        reservation.setReservationStatus("PENDING");
        reservation.setSpecialRequest(req.specialRequest());
        reservation = reservationRepository.saveAndFlush(reservation);

        ReservationRoom line = new ReservationRoom();
        line.setReservation(reservation);
        line.setRoomType(type);
        line.setRoom(room);
        line.setGuestCount(req.guests().shortValue());
        line.setNightlyPrice(nightly);
        line.setCheckinDate(req.checkin());
        line.setCheckoutDate(req.checkout());
        line.setRoomBookingStatus("ACTIVE");
        reservationRoomRepository.saveAndFlush(line); // Exclusion Constraint chặn trùng lịch ở đây

        history(reservation.getReservationId(), null, "PENDING", session, "Tạo phiếu đặt");
        activity(session, "RESERVATION_CREATE", reservation.getReservationId(), reservation.getReservationCode());
        return queryService.booking(reservation.getReservationId());
    }

    // ------------------------------------------------------------------ HỦY
    @Transactional
    public BookingDto cancel(Session session, Long reservationId, String reason) {
        Reservation reservation = lock(reservationId);
        ensureAccess(session, reservation);
        String status = reservation.getReservationStatus();
        if (!"PENDING".equals(status) && !"CONFIRMED".equals(status)) {
            throw new ApiException(HttpStatus.CONFLICT, "INVALID_STATUS",
                    "Chỉ hủy được phiếu ở trạng thái Chờ xác nhận hoặc Đã xác nhận (hiện tại: " + status + ")");
        }
        reservation.setReservationStatus("CANCELLED");
        if (reason != null && !reason.isBlank()) {
            reservation.setNote("Lý do hủy: " + reason.trim());
        }
        for (ReservationRoom line : reservationRoomRepository.findByReservationId(reservationId)) {
            if ("ACTIVE".equals(line.getRoomBookingStatus())) {
                line.setRoomBookingStatus("CANCELLED"); // phiếu hủy không còn chiếm phòng
            }
        }
        for (Payment p : paymentRepository.findByReservationId(reservationId)) {
            if ("SUCCESS".equals(p.getPaymentStatus())) {
                Refund refund = new Refund(); // trigger trong CSDL kiểm tra không hoàn quá số đã thu (BR53)
                refund.setPayment(p);
                if (session.isStaff() && session.employeeId() != null) {
                    refund.setEmployee(employeeRepository.getReferenceById(session.employeeId()));
                }
                refund.setRefundCode("RF" + shortId());
                refund.setRefundAmount(p.getAmount());
                refund.setRefundStatus("PENDING");
                refund.setReason("Hủy phiếu " + reservation.getReservationCode());
                refundRepository.save(refund);
            }
        }
        reservationRepository.flush();
        history(reservationId, status, "CANCELLED", session, reason == null || reason.isBlank() ? "Hủy phiếu" : reason.trim());
        activity(session, "RESERVATION_CANCEL", reservationId, reservation.getReservationCode());
        return queryService.booking(reservationId);
    }

    // ------------------------------------------------------------------ ĐỔI NGÀY (BR09)
    /** Chỉ đổi khi phiếu còn Chờ xác nhận hoặc Đã xác nhận; Exclusion Constraint kiểm tra lại trùng lịch khi cập nhật (409). */
    @Transactional
    public ChangeDatesResponse changeDates(Session session, Long reservationId, ChangeDatesRequest req) {
        if (!req.newCheckout().isAfter(req.newCheckin())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_DATES", "Ngày trả phải sau ngày nhận (tối thiểu 1 đêm)");
        }
        if (req.newCheckin().isBefore(LocalDate.now())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "CHECKIN_IN_PAST", "Ngày nhận phòng không được ở quá khứ");
        }
        Reservation reservation = lock(reservationId);
        ensureAccess(session, reservation);
        String status = reservation.getReservationStatus();
        if (!"PENDING".equals(status) && !"CONFIRMED".equals(status)) {
            throw new ApiException(HttpStatus.CONFLICT, "INVALID_STATUS",
                    "Chỉ đổi ngày khi phiếu còn Chờ xác nhận hoặc Đã xác nhận (hiện tại: " + status + ")");
        }
        BigDecimal oldTotal = queryService.payable(reservationId);
        List<ReservationRoom> targets = new ArrayList<>();
        for (ReservationRoom line : reservationRoomRepository.findByReservationId(reservationId)) {
            if ("ACTIVE".equals(line.getRoomBookingStatus())
                    && (req.reservationRoomId() == null || req.reservationRoomId().equals(line.getReservationRoomId()))) {
                targets.add(line);
            }
        }
        if (targets.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "RESERVATION_ROOM_NOT_FOUND", "Không tìm thấy phòng đang hiệu lực để đổi ngày");
        }
        for (ReservationRoom line : targets) {
            RoomType type = line.getRoomType();
            line.setCheckinDate(req.newCheckin());
            line.setCheckoutDate(req.newCheckout());
            line.setNightlyPrice(pricingService.averageNightly(type.getRoomTypeId(), type.getBasePrice(),
                    req.newCheckin(), req.newCheckout()));
            reservationRoomRepository.saveAndFlush(line); // Exclusion Constraint chặn trùng lịch ở đây
        }
        LocalDate minIn = null;
        LocalDate maxOut = null;
        for (ReservationRoom line : reservationRoomRepository.findByReservationId(reservationId)) {
            if ("CANCELLED".equals(line.getRoomBookingStatus())) {
                continue;
            }
            if (minIn == null || line.getCheckinDate().isBefore(minIn)) {
                minIn = line.getCheckinDate();
            }
            if (maxOut == null || line.getCheckoutDate().isAfter(maxOut)) {
                maxOut = line.getCheckoutDate();
            }
        }
        reservation.setExpectedCheckin(minIn);
        reservation.setExpectedCheckout(maxOut);
        reservationRepository.flush();
        activity(session, "RESERVATION_CHANGE_DATES", reservationId, reservation.getReservationCode());
        BigDecimal newTotal = queryService.payable(reservationId);
        return new ChangeDatesResponse(queryService.booking(reservationId), oldTotal, newTotal, newTotal.subtract(oldTotal));
    }

    // ------------------------------------------------------------------ XÁC NHẬN
    @Transactional
    public BookingDto confirm(Session session, Long reservationId) {
        Reservation reservation = lock(reservationId);
        if (!"PENDING".equals(reservation.getReservationStatus())) {
            throw new ApiException(HttpStatus.CONFLICT, "INVALID_STATUS", "Chỉ xác nhận được phiếu đang Chờ xác nhận");
        }
        reservation.setReservationStatus("CONFIRMED");
        reservationRepository.flush();
        history(reservationId, "PENDING", "CONFIRMED", session, "Xác nhận");
        activity(session, "RESERVATION_CONFIRM", reservationId, reservation.getReservationCode());
        return queryService.booking(reservationId);
    }

    // ------------------------------------------------------------------ NHẬN PHÒNG
    @Transactional
    public BookingDto checkIn(Session session, Long reservationId) {
        Reservation reservation = lock(reservationId);
        if (!"CONFIRMED".equals(reservation.getReservationStatus())) {
            throw new ApiException(HttpStatus.CONFLICT, "INVALID_STATUS", "Chỉ nhận phòng khi phiếu đã được xác nhận");
        }
        if (!allowEarlyCheckin && LocalDate.now().isBefore(reservation.getExpectedCheckin())) {
            throw new ApiException(HttpStatus.CONFLICT, "TOO_EARLY", "Chưa đến ngày nhận phòng " + reservation.getExpectedCheckin());
        }
        LocalDateTime now = LocalDateTime.now();
        for (ReservationRoom line : reservationRoomRepository.findByReservationId(reservationId)) {
            if (!"ACTIVE".equals(line.getRoomBookingStatus())) {
                continue;
            }
            Room room = line.getRoom();
            if (room == null) {
                List<Room> free = roomRepository.findFreeRooms(line.getRoomType().getRoomTypeId(),
                        line.getCheckinDate(), line.getCheckoutDate(), line.getReservationRoomId());
                if (free.isEmpty()) {
                    throw new ApiException(HttpStatus.CONFLICT, "NO_ROOM_TO_ASSIGN", "Không còn phòng trống để gán");
                }
                room = free.get(0);
                line.setRoom(room);
                reservationRoomRepository.flush();
            }
            RoomAssignment assignment = new RoomAssignment();
            assignment.setReservationRoom(line);
            assignment.setRoom(room);
            assignment.setAssignedFrom(now);
            if (session.isStaff() && session.employeeId() != null) {
                assignment.setAssignedBy(employeeRepository.getReferenceById(session.employeeId()));
            }
            roomAssignmentRepository.saveAndFlush(assignment); // Exclusion Constraint chặn một phòng có hai khách cùng lúc
        }
        reservation.setReservationStatus("CHECKED_IN");
        reservation.setActualCheckin(now);
        reservationRepository.flush();
        history(reservationId, "CONFIRMED", "CHECKED_IN", session, "Nhận phòng");
        activity(session, "RESERVATION_CHECKIN", reservationId, reservation.getReservationCode());
        return queryService.booking(reservationId);
    }

    // ------------------------------------------------------------------ TRẢ PHÒNG
    @Transactional
    public BookingDto checkOut(Session session, Long reservationId) {
        Reservation reservation = lock(reservationId);
        if (!"CHECKED_IN".equals(reservation.getReservationStatus())) {
            throw new ApiException(HttpStatus.CONFLICT, "INVALID_STATUS", "Chỉ trả phòng khi khách đang ở");
        }
        BigDecimal due = queryService.payable(reservationId).subtract(queryService.paid(reservationId));
        if (due.signum() > 0) {
            throw new ApiException(HttpStatus.CONFLICT, "UNPAID_BALANCE",
                    "Còn phải thu " + due.toPlainString() + " đ trước khi trả phòng");
        }
        LocalDateTime now = LocalDateTime.now();
        List<ReservationRoom> lines = reservationRoomRepository.findByReservationId(reservationId);
        List<Long> ids = new ArrayList<>();
        for (ReservationRoom line : lines) {
            ids.add(line.getReservationRoomId());
        }
        if (!ids.isEmpty()) {
            for (RoomAssignment a : roomAssignmentRepository.findOpenByLines(ids)) {
                a.setAssignedTo(now);
            }
        }
        for (ReservationRoom line : lines) {
            if ("ACTIVE".equals(line.getRoomBookingStatus())) {
                line.setRoomBookingStatus("COMPLETED");
            }
        }
        reservation.setReservationStatus("COMPLETED");
        reservation.setActualCheckout(now);
        reservationRepository.flush();
        history(reservationId, "CHECKED_IN", "COMPLETED", session, "Trả phòng");
        activity(session, "RESERVATION_CHECKOUT", reservationId, reservation.getReservationCode());
        return queryService.booking(reservationId);
    }

    // ------------------------------------------------------------------ THU TIỀN
    @Transactional
    public BookingDto pay(Session session, Long reservationId, BigDecimal amount, String method) {
        Reservation reservation = lock(reservationId);
        ensureAccess(session, reservation); // khách chỉ thanh toán phiếu của mình (BR13)
        String status = reservation.getReservationStatus();
        if ("CANCELLED".equals(status) || "COMPLETED".equals(status) || "NO_SHOW".equals(status)) {
            throw new ApiException(HttpStatus.CONFLICT, "INVALID_STATUS", "Không thể thu tiền cho phiếu ở trạng thái " + status);
        }
        BigDecimal due = queryService.payable(reservationId).subtract(queryService.paid(reservationId));
        if (due.signum() <= 0) {
            throw new ApiException(HttpStatus.CONFLICT, "ALREADY_PAID", "Phiếu đã thanh toán đủ");
        }
        BigDecimal pay = amount == null ? due : amount;
        if (pay.signum() <= 0 || pay.compareTo(due) > 0) {
            throw new ApiException(HttpStatus.CONFLICT, "OVERPAYMENT", "Số tiền không hợp lệ; còn phải thu " + due.toPlainString() + " đ");
        }
        Payment payment = new Payment();
        payment.setReservation(reservation);
        if (session.isStaff() && session.employeeId() != null) {
            payment.setEmployee(employeeRepository.getReferenceById(session.employeeId()));
        }
        payment.setPaymentCode("PAY" + shortId());
        payment.setAmount(pay);
        payment.setPaymentMethod(method == null || method.isBlank() ? "CASH" : method.trim());
        payment.setPaymentType("CHECKED_IN".equals(status) ? "ROOM_PAYMENT" : "DEPOSIT");
        payment.setPaymentStatus("SUCCESS");
        payment.setNote("Thu tiền tại quầy");
        paymentRepository.saveAndFlush(payment);
        activity(session, "PAYMENT_RECORD", reservationId, payment.getPaymentCode());
        return queryService.booking(reservationId);
    }

    // ------------------------------------------------------------------ TRẠNG THÁI PHÒNG
    @Transactional
    public void setRoomStatus(Session session, Long roomId, String status) {
        if (!"ACTIVE".equals(status) && !"MAINTENANCE".equals(status) && !"INACTIVE".equals(status)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_ROOM_STATUS", "Trạng thái phòng phải là ACTIVE, MAINTENANCE hoặc INACTIVE");
        }
        Room room = roomRepository.findById(roomId).orElseThrow(() ->
                new ApiException(HttpStatus.NOT_FOUND, "ROOM_NOT_FOUND", "Không tìm thấy phòng " + roomId));
        if (!"ACTIVE".equals(status) && roomRepository.countOpenAssignments(roomId) > 0) {
            throw new ApiException(HttpStatus.CONFLICT, "ROOM_OCCUPIED", "Phòng đang có khách, không thể đổi sang bảo trì");
        }
        room.setRoomStatus(status);
        roomRepository.flush();
        activityOf(session, "ROOM_STATUS", "ROOM", roomId, status);
    }

    // ------------------------------------------------------------------ TIỆN ÍCH
    private Reservation lock(Long reservationId) {
        return reservationRepository.findByIdForUpdate(reservationId).orElseThrow(() ->
                new ApiException(HttpStatus.NOT_FOUND, "RESERVATION_NOT_FOUND", "Không tìm thấy phiếu đặt " + reservationId));
    }

    private void ensureAccess(Session session, Reservation reservation) {
        if (session.isCustomer() && !reservation.getCustomer().getCustomerId().equals(session.customerId())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "FORBIDDEN", "Bạn không có quyền với phiếu đặt này");
        }
    }

    private void history(Long reservationId, String oldStatus, String newStatus, Session session, String reason) {
        jdbc.update(Sql.HISTORY_INSERT, reservationId, oldStatus, newStatus, session.accountId(), reason);
    }

    /** Ghi nhật ký thao tác; chỉ đưa mã và trạng thái (không có văn bản người dùng) vào JSON. */
    private void activity(Session session, String action, Long entityId, String ref) {
        activityOf(session, action, "RESERVATION", entityId, ref);
    }

    private void activityOf(Session session, String action, String entityType, Long entityId, String ref) {
        String detail = "{\"ref\":\"" + ref.replaceAll("[^A-Za-z0-9_-]", "") + "\"}";
        jdbc.update(Sql.ACTIVITY_INSERT, session.accountId(), action, entityType, entityId, detail);
    }

    private String shortId() {
        return LocalDate.now().format(DateTimeFormatter.BASIC_ISO_DATE).substring(2)
                + UUID.randomUUID().toString().replace("-", "").substring(0, 5).toUpperCase();
    }
}
