package com.saludya.telemedi.repository;
import com.saludya.telemedi.model.Appointment;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Collection;
public interface AppointmentRepository extends JpaRepository<Appointment, Long> {
    List<Appointment> findByPatientIdOrderByAppointmentDateAsc(String patientId);
    List<Appointment> findByDoctorIdOrderByAppointmentDateAsc(String doctorId);
    boolean existsByDoctorIdAndAppointmentDateAndTimeAndStatusNotIn(
        String doctorId, java.time.LocalDate appointmentDate, String time, Collection<String> excludedStatuses);
}
