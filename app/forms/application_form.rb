# frozen_string_literal: true

class ApplicationForm < Voids::Base
  include Voids::PermittedParams
  include NormalizationConcern
end
