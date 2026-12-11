with monthly_revenue as (
	select 
		date(date_trunc('month',payment_date)) as payment_month,
		user_id,
		sum(revenue_amount_usd) as total_revenue
	from project.games_payments
group by 1 , 2),
settlement_months as (
	select user_id, payment_month, total_revenue,
		date(payment_month - interval '1' month) as previous_calendar_month,
		date(payment_month + interval '1' month) as next_calendar_month,
		lag(payment_month) over (partition by user_id order by payment_month) as previous_paid_month,
		lag(total_revenue) over (partition by user_id order by payment_month) as previous_paid_month_revenue,
		lead(payment_month) over (partition by user_id order by payment_month) as next_paid_month
	from monthly_revenue
),
metrics as (
	select
		user_id,
	    payment_month,
	    total_revenue,
	    previous_calendar_month,
	    next_calendar_month,
	    previous_paid_month,
	    previous_paid_month_revenue,
	    next_paid_month,
		case 
			when previous_paid_month is null then 1 
		end as new_paid_users,  											
		case 
			when previous_paid_month is null then total_revenue  
		end as new_MRR, 													
		case 
			when previous_paid_month is not null and previous_paid_month <> previous_calendar_month then 1
		end as returned_users, 												
				case 
			when previous_paid_month is not null and previous_paid_month <> previous_calendar_month then total_revenue 
		end as returned_revenue, 											
		case 
			when previous_paid_month = previous_calendar_month
				and total_revenue > previous_paid_month_revenue then total_revenue - previous_paid_month_revenue
		end as expansion_revenue,											
		case 
			when previous_paid_month = previous_calendar_month
				and total_revenue < previous_paid_month_revenue then total_revenue - previous_paid_month_revenue
		end as contraction_revenue,											
		case 
			when next_paid_month is null 
				or next_paid_month <> next_calendar_month then 1
		end as churned_users,												
		case 
			when next_paid_month is null 
				or next_paid_month <> next_calendar_month then total_revenue
		end as churned_revenue,		
		case 
			when next_paid_month is null 
				or next_paid_month <> next_calendar_month then next_calendar_month 
		end as churn_month		
	from settlement_months
)
select 
	m.payment_month,
	m.user_id,
	gpu.language,
	gpu.age,
	gpu.game_name,
	gpu.has_older_device_model,
	m.total_revenue,
	m.new_paid_users,
	m.new_mrr,
	m.returned_users,
	m.returned_revenue,
	m.expansion_revenue,
	m.contraction_revenue,
	m.churned_users,
	m.churned_revenue 
from metrics m
left join project.games_paid_users gpu using (user_id);
