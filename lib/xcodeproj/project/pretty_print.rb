module Xcodeproj
  class Project
    # Presents projects and their objects both to the show command and to Ruby's PP.
    module PrettyPrint
      # With no printer, return the display representation used by xcodeproj show.
      # When called by PP, let the printer format that representation at its current
      # indentation and line width.
      #
      def pretty_print(printer = nil)
        value = pretty_print_value
        printer ? printer.pp(value) : value
      end
    end
  end
end
