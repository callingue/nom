require "test_helper"

module Orders
  class CreateTest < ActiveSupport::TestCase
    include ActiveJob::TestHelper

    self.fixture_table_names = []

    setup do
      @customer = User.create!(telegram_id: 4_000_000_030, first_name: "Анна")
      @family = Family.create!(name: "Семья", invite_code: "create-order-family")
      @family.family_members.create!(user: @customer)
      @category = @family.categories.create!(name: "Завтрак")
      @dish = @category.dishes.create!(name: "Каша", weight_grams: 100, kcal: 200, protein: 10)
      @portion = @dish.portions.create!(name: "Большая", multiplier: 1.5)
      @base = @family.modifier_groups.create!(name: "Основа", is_required: true, scales_with_portion: true)
      @toppings = @family.modifier_groups.create!(name: "Добавки", is_multiple: true)
      @dish.modifier_groups.concat(@base, @toppings)
      @milk = @base.modifier_options.create!(name: "Молоко", weight_delta_grams: 20, kcal_delta: 40, protein_delta: 2)
      @honey = @toppings.modifier_options.create!(name: "Мёд", weight_delta_grams: 10, kcal_delta: 30, protein_delta: 1)
    end

    test "persists snapshots calculated from the selected catalog records" do
      order = create_order(
        items: [ item(modifier_option_ids: [ @milk.id, @honey.id ], quantity: 2, comment: "Для Анны") ],
        comment: "К завтраку",
        scheduled_for: "2027-01-15T08:30:00+03:00"
      ).reload

      assert_equal [ @family.id, @customer.id, "pending", nil ], order.attributes.values_at(
        "family_id", "customer_id", "status", "chef_id"
      )
      assert_equal "К завтраку", order.comment
      assert_equal Time.utc(2027, 1, 15, 5, 30), order.scheduled_for
      position = order.order_items.sole
      assert_equal [ @dish.id, 2, "Для Анны" ], position.attributes.values_at("dish_id", "quantity", "comment")

      @dish.update!(name: "Другое название", kcal: 300)
      @portion.update!(name: "Новая порция", multiplier: 2)
      @milk.update!(name: "Новое название", kcal_delta: 100)

      position.reload
      assert_equal "Каша", position.dish_name_snapshot
      assert_equal "Большая", position.portion_name_snapshot
      assert_equal [ "Молоко", "Мёд" ], position.modifiers_snapshot
      assert_equal(
        { "weight" => 380, "kcal" => 780, "protein" => 38.0, "fat" => 0.0, "carbs" => 0.0 },
        position.nutrition_snapshot
      )
    end

    test "accepts a dish with no portions, modifiers or nutrition data" do
      dish = @category.dishes.create!(name: "Чай")
      position = create_order(items: [ { "dish_id" => dish.id } ]).order_items.reload.sole

      assert_equal 1, position.quantity
      assert_nil position.portion_name_snapshot
      assert_empty position.modifiers_snapshot
      assert_empty position.nutrition_snapshot
    end

    test "rolls back both the order and saved positions when the second item fails" do
      add_staff(@family, :chef, 4_000_000_032)

      assert_no_enqueued_jobs only: NotifyChefJob do
        assert_no_difference [ "Order.count", "OrderItem.count" ] do
          assert_invalid :invalid_quantity, items: [ item, item(quantity: 0) ], index: 1
        end
      end
    end

    test "enqueues a notification for each chef of the family only after the outer transaction commits" do
      chefs = [ add_staff(@family, :chef, 4_000_000_032), add_staff(@family, :chef, 4_000_000_033) ]
      add_staff(@family, :admin, 4_000_000_034)
      other_family = Family.create!(name: "Другая семья", invite_code: "create-order-notification-other")
      add_staff(other_family, :chef, 4_000_000_035)
      order = nil

      assert_enqueued_jobs 2, only: NotifyChefJob do
        Order.transaction do
          assert_no_enqueued_jobs only: NotifyChefJob do
            order = create_order
          end
        end
      end

      chefs.each do |chef|
        assert_enqueued_with(job: NotifyChefJob, args: [ order.id, chef.id ])
      end
    end

    test "suppresses chef notifications when a caller rolls back an otherwise successful order" do
      add_staff(@family, :chef, 4_000_000_032)

      assert_no_enqueued_jobs only: NotifyChefJob do
        assert_no_difference [ "Order.count", "OrderItem.count" ] do
          Order.transaction do
            create_order
            raise ActiveRecord::Rollback
          end
        end
      end
    end

    test "rejects a customer without a membership in the family" do
      outsider = User.create!(telegram_id: 4_000_000_031, first_name: "Иван")

      assert_no_difference "Order.count" do
        assert_raises(Create::FamilyUnavailable) { create_order(customer: outsider) }
      end
    end

    test "rejects dishes from another family and unavailable dishes" do
      other_family = Family.create!(name: "Другая семья", invite_code: "create-order-other-family")
      foreign_dish = other_family.categories.create!(name: "Завтрак").dishes.create!(name: "Суп")
      assert_invalid :invalid_dish, items: [ item(dish_id: foreign_dish.id) ], index: 0

      @dish.update!(is_available: false)
      assert_invalid :dish_unavailable, items: [ item ], index: 0
    end

    test "requires a portion belonging to the selected dish when portions exist" do
      another_dish = @category.dishes.create!(name: "Чай")
      foreign_portion = another_dish.portions.create!(name: "Чашка")

      assert_invalid :portion_required, items: [ item(portion_id: nil) ], index: 0
      assert_invalid :invalid_portion, items: [ item(portion_id: foreign_portion.id) ], index: 0
    end

    test "checks required groups, single-choice limits and duplicate options" do
      water = @base.modifier_options.create!(name: "Вода")

      assert_invalid :required_modifier_missing, items: [ item(modifier_option_ids: []) ], index: 0
      assert_invalid :too_many_modifier_options, items: [ item(modifier_option_ids: [ @milk.id, water.id ]) ], index: 0
      assert_invalid :invalid_modifier_option_ids, items: [ item(modifier_option_ids: [ @milk.id, @milk.id ]) ], index: 0
    end

    test "rejects options from unlinked groups and groups linked across families" do
      unlinked_group = @family.modifier_groups.create!(name: "Без привязки")
      unlinked_option = unlinked_group.modifier_options.create!(name: "Лёд")
      other_family = Family.create!(name: "Другая семья", invite_code: "create-order-foreign-options")
      foreign_group = other_family.modifier_groups.create!(name: "Чужая группа")
      foreign_option = foreign_group.modifier_options.create!(name: "Масло")
      DishModifierGroup.insert_all!([ { dish_id: @dish.id, modifier_group_id: foreign_group.id } ])

      [ unlinked_option, foreign_option ].each do |option|
        assert_invalid :invalid_modifier_option, items: [ item(modifier_option_ids: [ @milk.id, option.id ]) ], index: 0
      end
    end

    test "rejects malformed carts and order fields" do
      assert_invalid :invalid_items, items: []
      assert_invalid :invalid_item, items: [ "dish" ], index: 0
      assert_invalid :invalid_quantity, items: [ item(quantity: 2.5) ], index: 0
      assert_invalid :invalid_quantity, items: [ item(quantity: 2_147_483_648) ], index: 0
      assert_invalid :invalid_comment, items: [ item(comment: []) ], index: 0
      assert_invalid :invalid_comment, comment: 123
      assert_invalid :invalid_scheduled_for, scheduled_for: "tomorrow"
    end

    private

    def add_staff(family, role, telegram_id)
      user = User.create!(telegram_id: telegram_id, first_name: "Повар")
      family.family_members.create!(user: user, role: role)
      user
    end

    def item(**overrides)
      { dish_id: @dish.id, portion_id: @portion.id, modifier_option_ids: [ @milk.id ] }.merge(overrides)
    end

    def create_order(customer: @customer, items: [ item ], **attributes)
      Create.new(family_id: @family.id, customer: customer, items: items, **attributes).call
    end

    def assert_invalid(code, index: nil, **attributes)
      error = assert_raises(Create::InvalidOrder) { create_order(**attributes) }

      assert_equal code, error.code
      index.nil? ? assert_nil(error.item_index) : assert_equal(index, error.item_index)
    end
  end
end
