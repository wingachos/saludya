package com.saludya.telemedi.controller;
import com.saludya.telemedi.model.Appointment;
import com.saludya.telemedi.service.AppointmentService;
import com.saludya.telemedi.view.CreateAppointmentRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController @RequestMapping("/api/appointments")
public class AppointmentController {
    private final AppointmentService service;
    public AppointmentController(AppointmentService service){this.service=service;}
    @GetMapping("/{id}") public Appointment one(@PathVariable Long id, @AuthenticationPrincipal Jwt jwt){return service.findById(id, jwt);}
    @GetMapping("/patient/{patientId}") public List<Appointment> byPatient(@PathVariable String patientId, @AuthenticationPrincipal Jwt jwt){return service.byPatient(patientId, jwt);}
    @GetMapping("/doctor/{doctorId}") public List<Appointment> byDoctor(@PathVariable String doctorId, @AuthenticationPrincipal Jwt jwt){return service.byDoctor(doctorId, jwt);}
    @PostMapping @ResponseStatus(HttpStatus.CREATED) public Appointment create(@Valid @RequestBody CreateAppointmentRequest request, @AuthenticationPrincipal Jwt jwt){return service.create(request, jwt);}
    @PatchMapping("/{id}/status") public Appointment status(@PathVariable Long id,@Valid @RequestBody StatusRequest request, @AuthenticationPrincipal Jwt jwt){return service.updateStatus(id,request.status(), jwt);}
    @DeleteMapping("/{id}") @ResponseStatus(HttpStatus.NO_CONTENT) public void delete(@PathVariable Long id, @AuthenticationPrincipal Jwt jwt){service.delete(id, jwt);}
    public record StatusRequest(@NotBlank String status){}
}
