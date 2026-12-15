# The kind of title that an address asks for (?kind=movies or ?kind=series), and the name
# that the catalogue gives to it.
module KindFilter
  extend ActiveSupport::Concern

  KINDS = { "movies" => "movie", "series" => "tv" }.freeze
  private_constant :KINDS

  private

  # What the address asks for, when the catalogue has such a kind.
  def requested_kind
    params[:kind] if KINDS.key?(params[:kind])
  end

  def catalogue_kind(requested) = KINDS[requested]

  # The way back: the word of the address for a kind that the catalogue names.
  def param_for_kind(catalogue_name) = KINDS.key(catalogue_name)
end
