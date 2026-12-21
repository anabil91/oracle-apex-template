create or replace package test_appointment_api
is
   --%suite(appointment_api)
   --%suitepath(app_owner.clinic)

   --%beforeeach
   procedure create_people;

   --%context(book_appointment)

      --%test(creates a booked appointment and returns its id)
      procedure book_creates_row;

      --%test(raises e_in_past for a past or missing time)
      procedure book_in_past;

      --%test(raises e_outside_hours before opening and when it would end after closing)
      procedure book_outside_hours;

      --%test(raises e_doctor_busy when the times overlap)
      --%throws(appointment_api.e_doctor_busy)
      procedure book_overlapping;

      --%test(allows back to back appointments)
      procedure book_back_to_back;

      --%test(allows the slot of a cancelled appointment)
      procedure book_cancelled_slot;

      --%test(raises no_data_found for an unknown procedure)
      --%throws(no_data_found)
      procedure book_unknown_procedure;

      --%test(raises no_data_found for an unknown doctor)
      --%throws(no_data_found)
      procedure book_unknown_doctor;

   --%endcontext

   --%context(cancel_appointment)

      --%test(sets the status to CANCELLED)
      procedure cancel_changes_status;

      --%test(raises e_not_booked the second time)
      --%throws(appointment_api.e_not_booked)
      procedure cancel_twice;

      --%test(raises e_not_booked for an unknown id)
      --%throws(appointment_api.e_not_booked)
      procedure cancel_unknown;

   --%endcontext

end test_appointment_api;
/
