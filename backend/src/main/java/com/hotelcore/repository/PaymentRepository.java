package com.hotelcore.repository;

import com.hotelcore.model.Payment;
import java.util.List;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.data.jpa.repository.JpaRepository;

public interface PaymentRepository extends JpaRepository<Payment, Long> {

    @Query("select p from Payment p where p.reservation.reservationId = :id order by p.paymentId")
    List<Payment> findByReservationId(@Param("id") Long id);
}
