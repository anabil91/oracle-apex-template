create or replace package test_clinic_assistant
is
   -- These tests hand a ready-made plan to route_plan, so they need no API key and send nothing out.
   -- The routes that call Gemini (DATA_QUESTION, GUIDE_QUESTION) are checked by hand: docs/clinic-ai/02-setup.md.

   --%suite(clinic_assistant)
   --%suitepath(app_owner.clinic)

   --%beforeeach
   procedure create_people;

   --%context(ask)

      --%test(asks for a question when it is empty, without calling the AI)
      procedure ask_empty;

      --%test(refuses a very long question, without calling the AI)
      procedure ask_too_long;

      --%test(says that Gemini is not connected when the profile is missing)
      procedure failure_no_profile;

      --%test(hides any other error from the user)
      procedure failure_other;

      --%test(recognises an apology that came instead of a query)
      procedure apology_is_recognised;

      --%test(does not mistake a query for an apology)
      procedure query_is_no_apology;

   --%endcontext

   --%context(route_plan)

      --%test(passes on a clarifying question)
      procedure route_clarify;

      --%test(politely refuses an unknown or missing intent)
      procedure route_out_of_scope;

      --%test(finds visits by meaning)
      procedure route_similar_visits;

      --%test(proposes a booking and books nothing yet)
      procedure route_booking_proposes;

      --%test(asks which patient when a name is not unique)
      procedure route_booking_ambiguous;

      --%test(says so when a name is unknown)
      procedure route_booking_unknown;

      --%test(asks for a date when it is missing or malformed)
      procedure route_booking_no_date;

      --%test(proposes a cancellation only for a booked appointment)
      procedure route_cancellation;

   --%endcontext

   --%context(confirm_action)

      --%test(books the appointment when the user confirms)
      procedure confirm_books;

      --%test(cancels the appointment when the user confirms)
      procedure confirm_cancels;

      --%test(works only once)
      procedure confirm_twice;

      --%test(refuses an expired request)
      procedure confirm_expired;

      --%test(refuses a request of another user)
      procedure confirm_other_user;

      --%test(shows a clean message when a business rule fails)
      procedure confirm_rule_broken;

   --%endcontext

   --%context(cancel_action)

      --%test(closes the request without booking)
      procedure cancel_closes_request;

      --%test(refuses an unknown request)
      procedure cancel_unknown;

   --%endcontext

   --%context(redact)

      --%test(removes the API key from an error text)
      procedure redact_key;

   --%endcontext

end test_clinic_assistant;
/
