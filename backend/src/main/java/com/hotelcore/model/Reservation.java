package com.hotelcore.model;

import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * BR16-BR24, BR64; UC-04, UC-06, UC-17, UC-18.
 * reservation_status: PENDING, CONFIRMED, CHECKED_IN, COMPLETED, CANCELLED, NO_SHOW.
 * employee = null khi khach tu dat online (BR64).
 */
@Entity
@Table(name = "reservations")
public class Reservation {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "reservation_id")
    private Long reservationId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "hotel_id", nullable = false)
    private Hotel hotel;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "customer_id", nullable = false)
    private Customer customer;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "employee_id")
    private Employee employee;

    @Column(name = "reservation_code", nullable = false, unique = true, length = 30)
    private String reservationCode;

    @Column(name = "booking_type", nullable = false, length = 20)
    private String bookingType;

    @CreationTimestamp
    @Column(name = "booking_date", nullable = false, updatable = false)
    private LocalDateTime bookingDate;

    @Column(name = "expected_checkin", nullable = false)
    private LocalDate expectedCheckin;

    @Column(name = "expected_checkout", nullable = false)
    private LocalDate expectedCheckout;

    @Column(name = "reservation_status", nullable = false, length = 20)
    private String reservationStatus = "PENDING";

    @Column(name = "special_request", columnDefinition = "TEXT")
    private String specialRequest;

    @Column(columnDefinition = "TEXT")
    private String note;

    @Column(name = "actual_checkin")
    private LocalDateTime actualCheckin;

    @Column(name = "actual_checkout")
    private LocalDateTime actualCheckout;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getReservationId() { return reservationId; }
    public void setReservationId(Long reservationId) { this.reservationId = reservationId; }

    public Hotel getHotel() { return hotel; }
    public void setHotel(Hotel hotel) { this.hotel = hotel; }

    public Customer getCustomer() { return customer; }
    public void setCustomer(Customer customer) { this.customer = customer; }

    public Employee getEmployee() { return employee; }
    public void setEmployee(Employee employee) { this.employee = employee; }

    public String getReservationCode() { return reservationCode; }
    public void setReservationCode(String reservationCode) { this.reservationCode = reservationCode; }

    public String getBookingType() { return bookingType; }
    public void setBookingType(String bookingType) { this.bookingType = bookingType; }

    public LocalDateTime getBookingDate() { return bookingDate; }
    public void setBookingDate(LocalDateTime bookingDate) { this.bookingDate = bookingDate; }

    public LocalDate getExpectedCheckin() { return expectedCheckin; }
    public void setExpectedCheckin(LocalDate expectedCheckin) { this.expectedCheckin = expectedCheckin; }

    public LocalDate getExpectedCheckout() { return expectedCheckout; }
    public void setExpectedCheckout(LocalDate expectedCheckout) { this.expectedCheckout = expectedCheckout; }

    public String getReservationStatus() { return reservationStatus; }
    public void setReservationStatus(String reservationStatus) { this.reservationStatus = reservationStatus; }

    public String getSpecialRequest() { return specialRequest; }
    public void setSpecialRequest(String specialRequest) { this.specialRequest = specialRequest; }

    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }

    public LocalDateTime getActualCheckin() { return actualCheckin; }
    public void setActualCheckin(LocalDateTime actualCheckin) { this.actualCheckin = actualCheckin; }

    public LocalDateTime getActualCheckout() { return actualCheckout; }
    public void setActualCheckout(LocalDateTime actualCheckout) { this.actualCheckout = actualCheckout; }
}
