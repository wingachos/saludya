package com.saludya.telemedi.controller;
import com.saludya.telemedi.exception.NotFoundException;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import java.time.Instant;
import java.util.Map;
@RestControllerAdvice
public class ApiExceptionHandler {
    @ExceptionHandler(NotFoundException.class) @ResponseStatus(HttpStatus.NOT_FOUND)
    public Map<String,Object> notFound(NotFoundException e){return Map.of("timestamp",Instant.now(),"status",404,"error","Not Found","message",e.getMessage());}
    @ExceptionHandler(Exception.class) @ResponseStatus(HttpStatus.BAD_REQUEST)
    public Map<String,Object> badRequest(Exception e){return Map.of("timestamp",Instant.now(),"status",400,"error","Bad Request","message",e.getMessage()==null?"Solicitud inválida":e.getMessage());}
}
