module MyModule::SubscriptionPayment {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;
    use aptos_framework::timestamp;
    
    /// Struct representing a subscription service
    struct Subscription has store, key {
        monthly_fee: u64,        // Monthly subscription fee in tokens
        total_revenue: u64,      // Total revenue collected
        last_payment: u64,       // Timestamp of last payment
        subscriber: address,     // Address of the subscriber
    }
    
    /// Error codes
    const E_PAYMENT_TOO_EARLY: u64 = 1;
    const E_SUBSCRIPTION_NOT_FOUND: u64 = 2;
    
    /// Function to create a new subscription plan
    public fun create_subscription(
        service_provider: &signer, 
        subscriber: address, 
        monthly_fee: u64
    ) {
        let subscription = Subscription {
            monthly_fee,
            total_revenue: 0,
            last_payment: 0,
            subscriber,
        };
        move_to(service_provider, subscription);
    }
    
    /// Function for subscriber to make monthly payment
    public fun pay_subscription(
        subscriber: &signer, 
        service_provider: address
    ) acquires Subscription {
        let subscriber_addr = signer::address_of(subscriber);
        
        // Check if subscription exists
        assert!(exists<Subscription>(service_provider), E_SUBSCRIPTION_NOT_FOUND);
        
        let subscription = borrow_global_mut<Subscription>(service_provider);
        let current_time = timestamp::now_seconds();
        
        // Check if enough time has passed (30 days = 2592000 seconds)
        assert!(
            current_time >= subscription.last_payment + 2592000, 
            E_PAYMENT_TOO_EARLY
        );
        
        // Transfer payment from subscriber to service provider
        let payment = coin::withdraw<AptosCoin>(subscriber, subscription.monthly_fee);
        coin::deposit<AptosCoin>(service_provider, payment);
        
        // Update subscription data
        subscription.total_revenue = subscription.total_revenue + subscription.monthly_fee;
        subscription.last_payment = current_time;
    }
}