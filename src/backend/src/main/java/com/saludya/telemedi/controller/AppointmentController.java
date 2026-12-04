package com.saludya.telemedi.controller;
import com.saludya.telemedi.model.Appointment;
import com.saludya.telemedi.service.AppointmentService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import java.util.List;
@RestController @RequestMapping("/api/appointments")
public class AppointmentController {
    private final AppointmentService service;
    public AppointmentController(AppointmentService service){this.service=service;}
    @GetMapping public List<Appointment> all(){return service.findAll();}
    @GetMapping("/{id}") public Appointment one(@PathVariable Long id){return service.findById(id);}
    @GetMapping("/patient/{patientId}") public List<Appointment> byPatient(@PathVariable String patientId){return service.byPatient(patientId);}
    @GetMapping("/doctor/{doctorId}") public List<Appointment> byDoctor(@PathVariable String doctorId){return service.byDoctor(doctorId);}
    @PostMapping @ResponseStatus(HttpStatus.CREATED) public Appointment create(@Valid @RequestBody CreateAppointment request){return service.create(request.appointment(),request.doctorId());}
    @PatchMapping("/{id}/status") public Appointment status(@PathVariable Long id,@Valid @RequestBody StatusRequest request){return service.updateStatus(id,request.status());}
    @DeleteMapping("/{id}") @ResponseStatus(HttpStatus.NO_CONTENT) public void delete(@PathVariable Long id){service.delete(id);}
    public record CreateAppointment(@Valid Appointment appointment,@NotBlank String doctorId){}
    public record StatusRequest(@NotBlank String status){}
}
