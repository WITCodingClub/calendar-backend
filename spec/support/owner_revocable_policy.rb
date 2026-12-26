# frozen_string_literal: true

# For a policy of a record that any signed-in user can list and create, and
# that only its owner can revoke.
RSpec.shared_examples "an owner-revocable policy" do |model, factory|
  let(:owner)    { create(:user) }
  let(:stranger) { create(:user) }
  let(:record)   { create(factory, user: owner) }

  it "lets any signed-in person list and create" do
    expect(described_class.new(stranger, model)).to have_attributes(index?: true, create?: true)
    expect(described_class.new(nil, model)).to have_attributes(index?: false, create?: false)
  end

  it "lets only the owner revoke" do
    expect(described_class.new(owner, record).destroy?).to be(true)
    expect(described_class.new(stranger, record).destroy?).to be(false)
    expect(described_class.new(nil, record).destroy?).to be(false)
  end

  it "scopes to the person's own records" do
    other_record = create(factory, user: stranger)

    expect(described_class::Scope.new(owner, model).resolve).to contain_exactly(record)
    expect(described_class::Scope.new(stranger, model).resolve).to contain_exactly(other_record)
    expect(described_class::Scope.new(nil, model).resolve).to be_empty
  end
end
