
select count(*) from( (select team_home from football_teams) union (select team_away from football_teams) );


select team, sum(sum) from
(select team, sum(sum) from (
select team_home as team, sum(score_team_won) from football_teams where result = 'w1' or result = 'dr' group by team_home 
union all 
select team_home as team, sum(score_team_lost) from football_teams where result = 'w2' group by team_home
) group by team
union all
select team, sum(sum) from(
select team_away as team, sum(score_team_won) from football_teams where result = 'w2' or result = 'dr' group by team_away 
union all
select team_away as team, sum(score_team_lost) from football_teams where result = 'w1' group by team_away 
) group by team)
group by team;

select * from
(select team, sum(sum) from
(select team, sum(sum) from (
select team_home as team, sum(score_team_won) from football_teams where result = 'w1' or result = 'dr' group by team_home 
union all 
select team_home as team, sum(score_team_lost) from football_teams where result = 'w2' group by team_home
) group by team
union all
select team, sum(sum) from(
select team_away as team, sum(score_team_won) from football_teams where result = 'w2' or result = 'dr' group by team_away 
union all
select team_away as team, sum(score_team_lost) from football_teams where result = 'w1' group by team_away 
) group by team)
group by team)
where length(team) <=5
order by sum desc
offset 1 rows
fetch next 1 rows only;

select team, abs(home_sum-away_sum) as diff from
(select team, sum(sum) as home_sum from (
select team_home as team, sum(score_team_won) from football_teams where result = 'w1' or result = 'dr' group by team_home 
union all 
select team_home as team, sum(score_team_lost) from football_teams where result = 'w2' group by team_home
) group by team)
join
(select team, sum(sum) as away_sum from(
select team_away as team, sum(score_team_won) from football_teams where result = 'w2' or result = 'dr' group by team_away 
union all
select team_away as team, sum(score_team_lost) from football_teams where result = 'w1' group by team_away 
) group by team)
using (team)
order by diff desc
fetch next 1 rows only;

select home_or_away, max(team_score), min(team_score), avg(team_score) from
(select team_home as team, 'home' as home_or_away, score_team_won as team_score from football_teams where result = 'w1' or result = 'dr' 
union all 
select team_home as team, 'home' as home_or_away, score_team_lost as team_score from football_teams where result = 'w2'
union all 
select team_away as team, 'away' as home_or_away, score_team_won from football_teams where result = 'w2' or result = 'dr'
union all
select team_away as team, 'away' as home_or_away, score_team_lost from football_teams where result = 'w1')
group by home_or_away;
