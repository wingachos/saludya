package com.saludya.telemedi.service;
import com.saludya.telemedi.exception.NotFoundException;
import com.saludya.telemedi.model.Appointment;
import com.saludya.telemedi.model.Doctor;
import com.saludya.telemedi.repository.AppointmentRepository;
import com.saludya.telemedi.exception.ConflictException;
import com.saludya.telemedi.view.CreateAppointmentRequest;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Service;
import java.util.List;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Set;
@Service
public class AppointmentService {
    private final AppointmentRepository repository; private final DoctorService doctors;
    public AppointmentService(AppointmentRepository repository, DoctorService doctors){this.repository=repository;this.doctors=doctors;}
    private static final Set<String> CLOSED_STATUSES = Set.of("Cancelada", "Rechazada");
    private static final Set<String> ALL_STATUSES = Set.of("Pendiente", "Confirmada", "Rechazada", "Completada", "Cancelada");

    public List<Appointment> byPatient(String id, Jwt jwt){
        requireSelfOrAdmin(id, jwt);
        return repository.findByPatientIdOrderByAppointmentDateAsc(id);
    }
    public List<Appointment> byDoctor(String id, Jwt jwt){
        requireSelfOrAdmin(id, jwt);
        return repository.findByDoctorIdOrderByAppointmentDateAsc(id);
    }
    public Appointment findById(Long id, Jwt jwt){
        Appointment appointment = repository.findById(id).orElseThrow(()->new NotFoundException("Cita no encontrada: "+id));
        requireParticipantOrAdmin(appointment, jwt);
        return appointment;
    }
    public Appointment create(CreateAppointmentRequest request, Jwt jwt){
        if (request.appointmentDate().isBefore(LocalDate.now(ZoneId.of("America/Lima")))) throw new IllegalArgumentException("La fecha de la cita ya pasó.");
        Doctor doctor = doctors.findOptional(request.doctorId()).orElseGet(() -> doctors.save(new Doctor(
            request.doctorId(), request.doctorName(), request.specialty(), request.rating(), request.nextSlot(),
            request.photoUrl(), request.location(), request.verified())));
        if (repository.existsByDoctorIdAndAppointmentDateAndTimeAndStatusNotIn(
            doctor.getId(), request.appointmentDate(), request.time(), CLOSED_STATUSES)) {
            throw new ConflictException("Ese horario ya está reservado.");
        }
        String email = jwt.getClaimAsString("email");
        String name = jwt.getClaimAsString("name");
        if (name == null || name.isBlank()) name = email == null ? "Paciente SaludYA" : email.split("@")[0];
        Appointment appointment = new Appointment(jwt.getSubject(), name, email, doctor,
            request.appointmentDate(), request.time(), request.reason(), request.mode());
        return repository.save(appointment);
    }
    public Appointment updateStatus(Long id,String status, Jwt jwt){
        Appointment appointment = repository.findById(id).orElseThrow(()->new NotFoundException("Cita no encontrada: "+id));
        boolean admin = isAdmin(jwt);
        boolean patient = appointment.getPatientId().equals(jwt.getSubject());
        boolean doctor = appointment.getDoctor().getId().equals(jwt.getSubject());
        if (!admin && !patient && !doctor) throw new AccessDeniedException("No tienes acceso a esta cita.");
        if (!ALL_STATUSES.contains(status)) throw new IllegalArgumentException("Estado de cita no válido.");
        if (Set.of("Cancelada", "Rechazada", "Completada").contains(appointment.getStatus()))
            throw new ConflictException("La cita ya está cerrada y no admite cambios.");
        if (!admin && patient && !status.equals("Cancelada")) throw new AccessDeniedException("El paciente solo puede cancelar su cita.");
        if (!admin && doctor) {
            boolean allowed = appointment.getStatus().equals("Pendiente")
                ? Set.of("Confirmada", "Rechazada", "Cancelada").contains(status)
                : Set.of("Completada", "Cancelada").contains(status);
            if (!allowed) throw new ConflictException("La transición solicitada no está permitida.");
        }
        appointment.setStatus(status);
        return repository.save(appointment);
    }
    public void delete(Long id, Jwt jwt){
        Appointment appointment = repository.findById(id).orElseThrow(()->new NotFoundException("Cita no encontrada: "+id));
        requireParticipantOrAdmin(appointment, jwt);
        repository.delete(appointment);
    }
    private void requireSelfOrAdmin(String id, Jwt jwt) {
        if (!id.equals(jwt.getSubject()) && !isAdmin(jwt)) throw new AccessDeniedException("No tienes acceso a estos datos.");
    }
    private void requireParticipantOrAdmin(Appointment appointment, Jwt jwt) {
        String uid = jwt.getSubject();
        if (!isAdmin(jwt) && !appointment.getPatientId().equals(uid) && !appointment.getDoctor().getId().equals(uid))
            throw new AccessDeniedException("No tienes acceso a esta cita.");
    }
    private boolean isAdmin(Jwt jwt) {
        if ("admin".equals(jwt.getClaimAsString("role"))) return true;
        Object roles = jwt.getClaims().get("roles");
        return roles instanceof List<?> list && list.contains("admin");
    }
}
