create or replace package clinic_assistant
   authid definer
is
   /**
    * The AI assistant. Three steps per question:
    *   1. ask             sends the question to the AI, which answers with a small JSON plan
    *   2. route_plan      runs the plan here, in the database
    *   3. confirm_action  runs when the user clicks the button. The AI cannot trigger it.
    * Every function returns JSON for the page: {"type": "text|table|confirm|error", "text": ..., ...}
    */

   e_unavailable exception;
   pragma exception_init(e_unavailable, -20110);

   -- Created by scripts/setup/create_ai_profiles.sql
   c_chat_profile constant varchar2(30) := 'CLINIC_CHAT';
   c_data_profile constant varchar2(30) := 'CLINIC_DATA';

   /** pio_context: short summary of the conversation so far, kept by the page between questions. */
   function ask(
      pi_question in     varchar2,
      pio_context in out varchar2
   ) return clob;

   /** Runs a plan. Public so it can be tested without calling the AI. */
   function route_plan(
      pi_plan     in clob,
      pi_question in varchar2
   ) return clob;

   function confirm_action(
      pi_action_id in ai_pending_actions.action_id%type
   ) return clob;

   function cancel_action(
      pi_action_id in ai_pending_actions.action_id%type
   ) return clob;

   /** Removes API keys from an error text. Oracle puts the Gemini key in the URL it reports. */
   function redact(
      pi_text in varchar2
   ) return varchar2;

   /** What the user is told when ASK fails. Never the real error, which can hold the API key. */
   function failure_message(
      pi_sqlcode in pls_integer
   ) return varchar2;

   /** True when SHOWSQL answered with an apology instead of a query. Asking once more usually helps. */
   function is_apology(
      pi_text in clob
   ) return boolean;

end clinic_assistant;
/
