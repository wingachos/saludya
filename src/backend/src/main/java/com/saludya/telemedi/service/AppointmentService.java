package com.saludya.telemedi.service;
import com.saludya.telemedi.exception.NotFoundException;
import com.saludya.telemedi.model.Appointment;
import com.saludya.telemedi.repository.AppointmentRepository;
import org.springframework.stereotype.Service;
import java.util.List;
@Service
public class AppointmentService {
    private final AppointmentRepository repository; private final DoctorService doctors;
    public AppointmentService(AppointmentRepository repository, DoctorService doctors){this.repository=repository;this.doctors=doctors;}
    public List<Appointment> findAll(){return repository.findAll();}
    public List<Appointment> byPatient(String id){return repository.findByPatientIdOrderByAppointmentDateAsc(id);}
    public List<Appointment> byDoctor(String id){return repository.findByDoctorIdOrderByAppointmentDateAsc(id);}
    public Appointment findById(Long id){return repository.findById(id).orElseThrow(()->new NotFoundException("Cita no encontrada: "+id));}
    public Appointment create(Appointment appointment, String doctorId){appointment.setDoctor(doctors.findById(doctorId));return repository.save(appointment);}
    public Appointment updateStatus(Long id,String status){Appointment a=findById(id);a.setStatus(status);return repository.save(a);}
    public void delete(Long id){if(!repository.existsById(id))throw new NotFoundException("Cita no encontrada: "+id);repository.deleteById(id);}
}
