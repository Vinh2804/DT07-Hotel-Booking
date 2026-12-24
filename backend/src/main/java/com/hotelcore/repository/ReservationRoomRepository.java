package com.hotelcore.repository;

import com.hotelcore.model.ReservationRoom;
import java.util.List;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ReservationRoomRepository extends JpaRepository<ReservationRoom, Long> {

    @Query("select rr from ReservationRoom rr where rr.reservation.reservationId = :id order by rr.reservationRoomId")
    List<ReservationRoom> findByReservationId(@Param("id") Long id);
}
