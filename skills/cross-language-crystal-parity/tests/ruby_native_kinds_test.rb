# frozen_string_literal: true

require 'minitest/autorun'
require_relative '../scripts/parity_inventory_lib'

class RubyNativeKindsTest < Minitest::Test
  def test_curated_filter_retains_native_and_historical_ruby_declarations
    declarations = {
      'class' => 'Widget',
      'module' => 'LegacyNamespace',
      'interface' => 'Namespace',
      'const' => 'VALUE',
      'func' => 'build',
      'method' => 'Namespace.build',
      'test' => 'test_build'
    }
    file = 'lib/sample.rb'
    items = declarations.merge('definition.module' => 'Namespace').map do |kind, name|
      scope = kind == 'test' ? 'test' : 'source'
      ParityInventory::Item.new(id: "#{file}::#{kind}::#{name}", kind: kind, scope: scope, file: file, name: name)
    end

    expected = items.reject { |item| item.kind == 'definition.module' }.sort_by(&:id)
    assert_equal expected, ParityInventory.curated_inventory_items(items, language: 'ruby')
  end
end
