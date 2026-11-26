/**
* Name: leave_prototype
* Author: Isabela Zeberio
*
* Agent-Based Model simulating Brexit opinion dynamics during the 2016 referendum campaign
* in London boroughs where pre-campaign voting intentions were predominantly pro-leave.
*
* This model tests the conditional effect of media influence on interpersonal communication,
* combining two theoretical mechanisms:
* 1. Media effects (direct vs. mediated by social networks)
* 2. Group pressure (off, opinion-change, or opinion-resistance)
*
* The model simulates a 70-day referendum campaign with 2,500 agents in a small-world network,
* initialized with empirical data from the British Election Study (BES).
*/


model leave_prototype

global {
	graph the_graph;
	string graph_type <- "small-world" among: ["small-world", "scale-free", "complete", "random"];
	string the_layout parameter: true init: "Circle" among: ["Circle", "Forced", "Grid"];
	int nb_nodes <- 2500;
	int nb_edges <- 12500 ;
	float p <- 0.2;
	int k <- 10;

	// Voter type distribution
	// Calculating agent percentages
	// Based on vote intention variable from British Election Study wave 7 (before the referendum campaign)
	float pct_leave <- 0.5443;
	float pct_undecided <- 0.0977;
	float pct_remain <- 0.3580;	

	// Calculating agent indexes 
	int leave_index <- floor(nb_nodes * pct_leave);
	int undecided_index <- leave_index + floor(nb_nodes * pct_undecided);

	// Readership percentages
	// Heard about EU from: Newspaper (including online) variable from Bristish Election Study wave 8 (during the referendum campaign)
	float pct_readership <- 0.6212;

	// Article type percentages
	// Based on UK Press Coverage of the EU Referendum by David A.L. Levy, Billur Aslan, Diego Bironzo
	float pct_article_leave <- 0.48; 
	float pct_article_remain <- 0.22; 
	float pct_article_mixed <- 0.26; 
	float pct_article_neutral <- (1 - pct_article_leave - pct_article_remain - pct_article_mixed);

	// Defining number of read and no read agents in simulation
	int read <- int(floor(nb_nodes * pct_readership));
	int no_read <- nb_nodes - read;

	// Generating placeholder reading lists
	list no_reading_list <- list_with(no_read, "false");

	// Defining number of article type agents in simulation
	int article_leave <- int(floor(read * pct_article_leave));
	int article_remain <- int(floor(read * pct_article_remain));
	int article_mixed <- int(floor(read * pct_article_mixed));
	int article_neutral <- int(read - article_leave - article_remain - article_mixed);

	// Generating placeholder article type list
	list article_leave_list <- list_with(article_leave, "pro-leave");
	list article_remain_list <- list_with(article_remain, "pro-remain");
	list article_mixed_list <- list_with(article_mixed, "mixed");
	list article_neutral_list <- list_with(article_neutral, "neutral");
	list combined_article_list <- article_leave_list + article_remain_list + article_mixed_list + article_neutral_list;

	// Final list for the article position
	list final_list <- shuffle(combined_article_list + no_reading_list);

	// Sensitivity analysis parameters - MUST BE MANUALLY CHANGED FOR EACH EXPERIMENT
	// These parameters are varied across 288 model configurations to test their
	// impact on model performance (see Table 2 in paper for full parameter ranges)

	// IMPORTANT: Homogeneity threshold - defines when a neighborhood is considered homogeneous
	// Possible range: 0.0 to 1.0 (proportion of neighbors that must share the same opinion)
	// Values tested in paper: [0.0, 0.4, 0.7, 1.0]
	float homogeneous_limit <- 0.00;

	// IMPORTANT: Similarity threshold - defines when neighbors are considered to think alike
	// Possible range: 0.0 to 1.0 (proportion of neighbors with same voting intention as the agent)
	// Values tested in paper: [0.0, 0.3, 0.5, 1.0]
	float similarity_limit <- 0.00;

	// IMPORTANT: agent and media reflex influx rate
	float media_effect_rate <- 0.02;
	float agent_effect_rate <- 0.02;

	// Numbers of days for the simulation. Need to balance with agent_effect_rate
	int days <- int(70 #days); // 10-weeks Referendum campaign

	// time = cycle * step
	// cycle is incremented by 1 at each simulation step
	float step <- 1 #day;
	// so our time represents days -> 2nd cycle = 2nd time = 2nd day
	reflex end when: time > days {
		do pause;
	}

	init {
		
		switch graph_type {
			match "random" {
				the_graph <- generate_random_graph(nb_nodes, nb_edges, true, node_agent, edge_agent);
			}

			match "scale-free" {
				the_graph <- generate_barabasi_albert(int(nb_nodes / 2), 5, nb_nodes, true, node_agent, edge_agent);
			}

			match "small-world" {
				the_graph <- generate_watts_strogatz(nb_nodes, p, k, true, node_agent, edge_agent);
			}

			match "complete" {
				the_graph <- generate_complete_graph(nb_nodes, true, node_agent, edge_agent);
			}

		}

		write the_graph;
		write "Edges : " + length(the_graph.edges);
		write "Nodes : " + length(the_graph.vertices);
	}
	
	// Choose the layout of the graph
	action layout_graph {
		write "Graph layout\n";
		switch the_layout {
			match "Circle" {
				do c_layout;
			}

			match "Grid" {
				do g_layout;
			}

			match "Forced" {
				do f_layout;
			}

		}

	}

	action c_layout {
		write "Circle classical layout : nodes are randomly placed on a circle";
		the_graph <- layout_circle(the_graph, world.shape, // The geometry to spatialize nodes in 
		false // Shuffle or not the nodes
);
	}

	action f_layout {
		write "Forced based layout : connected node pull each other, while unconnected node push each other away";
		the_graph <- layout_force(the_graph, world.shape, // The geometry to spatialize nodes in 
		0.4, // The pull/push force
		0.01, // The cooling rate of the algorithm
		100 // Maximum number of iterations
);
	}

	action g_layout {
		write "Homemade grid based layout : distributes nodes over a grid to minimize edge crossing";
		graph q <- layout_grid(the_graph, world.shape, // The geometry to spatialize nodes in
		1.5 // The ratio of possible grid position over the total number of nodes (should be higher than 1.0 )
);
	}

}

species edge_agent {

	aspect default {
		draw shape color: #black;
	}

}

species node_agent {
	// Voting preference
	float vote <- float(0.00, 1.00) min: 0.00 max: 1.00 with_precision 3;
	rgb agent_color <- #black;
	string voter_type;

	// Article information
	string article_type;
	rgb agent_border <- #black;
	string agent_readership;

	// Network composition 
	bool neighbours_think_alike;
	bool homogeneous_network;
	
	// Variable to store the dominant position in a neighbourhood
	string dominant_position;

	// Assigning attributes to each agent: Voting preference
	reflex set_vote when: time = 0 #day {
		if (int(name) < leave_index) {
			vote <- rnd(0.56, 1.00) with_precision 3;
			voter_type <- "leave";
			// Pro-leave color (255,0,0) The red component is set to a constant value of 255, maximum intensity
			// gradiant from red to white	
			agent_color <- rgb(255, 255 * (1 - (vote - 0.5) * 2), 255 * (1 - (vote - 0.5) * 2));
		} else if ((leave_index <= int(name)) and (int(name) < undecided_index)) {
			vote <- rnd(0.45, 0.55) with_precision 3;
			voter_type <- "undecided";
			// white
			agent_color <- rgb(255, 255, 255);
		} else {
			vote <- rnd(0.00, 0.44) with_precision 3;
			voter_type <- "remain";
			// Pro-remain, color (0,0,255) The blue component is set to a constant value of 255, maximum intensity
			// gradiant from blue to white
			agent_color <- rgb(255 * vote * 2, 255 * vote * 2, 255);
		}

	}

	// Assigning whether they read or not the news, and which type of article they read
	reflex set_newspaper when: time = 0 #day {
	// List the size of the agent population respecting the percentage of readers/non-readers
		string readership <- final_list[int(name)];
		if (readership = "false") {
			agent_readership <- "does not read";
			agent_border <- #grey;
			article_type <- "none";
		} else {
			agent_readership <- "reads";
			article_type <- readership;
			if (article_type = "pro-leave") {
				agent_border <- #red;
			}

			if (article_type = "pro-remain") {
				agent_border <- #blue;
			}

			if (article_type = "mixed") {
				agent_border <- #purple;
			}

			if (article_type = "neutral") {
				agent_border <- #orange;
			}

		}

	}

	// Reflex to determine if agents think like their neighbors based on vote intention
	reflex vote_neighbours when: time != 0 #cycle {
		// Initialize variables to count the number of neighbors with different voting intentions
		float n_leave <- 0.0;
		float n_remain <- 0.0;
		float n_undecided <- 0.0;
		

		// Get the list of neighbours for the current agent
		list<node_agent> neighbours <- list<node_agent>(the_graph neighbors_of (self));
//		write "neighbours of: " + self;
//		write neighbours;
//		write voter_type;

		// Loop through each neighbour to extract their voting type
		// Count the number of neighbours with each voting intention
		loop i over: neighbours {
			//write "my neighbours is " + i.name + " and is " + i.voter_type;
			if (i.voter_type = "leave") {
				n_leave <- n_leave + 1;
			} else if (i.voter_type = "remain") {
				n_remain <- n_remain + 1;
			} else if (i.voter_type = "undecided") {
				n_undecided <- n_undecided + 1;
			} else {
				write "error: " + i.voter_type;
			} }

//		write "n_leave: " + n_leave;
//		write "n_remain: " + n_remain;
//		write "n_undecided: " + n_undecided;

		// Calculate relative percentages of voting intentions among neighbours
		// What we want to know with this is the percentage of neighbours of a node that think like the node
		// If the percentage is bigger or equal than the similarity limit, then the node thinks like its neighbours
		// If it's smaller they think differently 
		float denominator <- n_remain + n_leave + n_undecided;
		if (denominator != 0) {
			float relative_pct_remain <- (n_remain / denominator);
    		float relative_pct_leave <- (n_leave / denominator);
   			float relative_pct_undecided <- (n_undecided / denominator);
   			
   			// Determine dominant position of the neighbourhood
   			if (relative_pct_remain >= relative_pct_leave and relative_pct_remain >= relative_pct_undecided){
   				 dominant_position <- "remain";
   			}
   			else if (relative_pct_leave >= relative_pct_remain and relative_pct_leave >= relative_pct_undecided){
   				dominant_position <- "leave";
   			}
   			else {
   				dominant_position <- "undecided";
   			}
   			
   			// Conditionals that allow each agent to know whether it thinks like its neighbours and whether it's in a homogenous neighbourhood
			if (voter_type = "remain") {
				// write "relative remain percentage: " + relative_pct_remain;
				if (relative_pct_remain > similarity_limit) {
					neighbours_think_alike <- true;
					// write "" + self + " thinks like its neighbours";
				} else {
					neighbours_think_alike <- false;
					// write "" + self + " does not thinks like its neighbours";
				}

				if ((n_leave / denominator) >= homogeneous_limit or 
					(n_remain / denominator) >= homogeneous_limit or 
					(n_undecided / denominator) >= homogeneous_limit){
					homogeneous_network <- true;
					// write "" + self + " is in a homogenous neighbourhood dominated by " + dominant_position;
							
				}
				else {
					homogeneous_network <- false;
					// write "" + self + " is in a heterogenous neighbourhood";
				}

			} else if (voter_type = "leave") {
				// write "relative leave percentage: " + relative_pct_leave;
				if (relative_pct_leave > similarity_limit) {
					neighbours_think_alike <- true;
					// write "" + self + " thinks like its neighbours";
				} else {
					neighbours_think_alike <- false;
					// write "" + self + " does not thinks like its neighbours";
				}
				
				if ((n_leave / denominator) >= homogeneous_limit or 
					(n_remain / denominator) >= homogeneous_limit or 
					(n_undecided / denominator) >= homogeneous_limit){
					homogeneous_network <- true;
					// write "" + self + " is in a homogenous neighbourhood dominated by " + dominant_position;
							
				}
				else {
					homogeneous_network <- false;
					// write "" + self + " is in a heterogenous neighbourhood";
					}
				

			} else if (voter_type = "undecided") {
				// write "relative undecided percentage: " + relative_pct_undecided;
				if (relative_pct_undecided > similarity_limit) {
					neighbours_think_alike <- true;
					// write "" + self + " thinks like its neighbours";
				} else {
					neighbours_think_alike <- false;
					// write "" + self + " does not thinks like its neighbours";
				}
				
				if ((n_leave / denominator) >= homogeneous_limit or 
					(n_remain / denominator) >= homogeneous_limit or 
					(n_undecided / denominator) >= homogeneous_limit){
					homogeneous_network <- true;
					// write "" + self + " is in a homogenous neighbourhood dominated by " + dominant_position;
							
				}
				else {
					homogeneous_network <- false;
					// write "" + self + " is in a heterogenous neighbourhood";
					}

			} } }
			
			
		// Media effect based on Filter hypothesis by Katz & Lazarsfeld
		// In homogenous networks:
		//		a) Congruent message => Opinion reinforcement: Strong influence
		// 		b) Conflicting message => Blockade: Weak influence
		// In heterogenous networks:
		// 		a) Open flank => Breakage: Medium influence
		reflex media {
			if(agent_readership = "reads"){
				if (homogeneous_network = true ){
					// Congruent message in a homogenous network => Opinion reinforcement: Strong influence
					if (dominant_position = "remain" and article_type = "pro-remain"){
						vote <- vote - media_effect_rate;
					}
					else if (dominant_position = "leave" and article_type = "pro-leave" ){
						vote <- vote + media_effect_rate;
					}
					
					// Conflicting message in a homogeneous => Blockade: Weak influence
					else if (dominant_position = "remain" and article_type = "pro-leave"){
						vote <- vote + ((media_effect_rate/2)/2); 
					}
					else if (dominant_position = "leave" and article_type = "pro-remain"){
						vote <- vote - ((media_effect_rate/2)/2); 
					}		
					
				}
					// In heterogenous networks Open flank => Breakage: Medium influence
				else if (homogeneous_network = false){
					if (article_type = "pro-remain") {
						vote <- vote - (media_effect_rate/2);
					}
					else if (article_type = "pro-leave") {
						vote <- vote + (media_effect_rate/2);
					}
				//  Based on Zaller's RAS theory two-sided information flow cancel each other
				// We don't expect mixed or neutral articles to have any impact on opinion
				else{
					vote <- vote;
				}
					
				}
			}
			
			else {
				// No media effect because the agent does not read any kind of newspaper
			}
			
			
			do update;
		}

		// Alternative mechanism: Direct media effect (for sensitivity analysis) ---
		// This reflex implements the 'direct' media mechanism where media influences
		// agents directly without being mediated by their social network composition.
		// To activate: Comment out 'reflex media' above and uncomment this reflex.
//		reflex media_direct {
//			if(agent_readership = "reads"){
//				if (article_type = "pro-remain"){
//					vote <- vote - media_effect_rate;
//					
//				}
//				else if (article_type = "pro-leave"){
//					vote <- vote + media_effect_rate;
//				}
//				// Based on Zaller's RAS theory two-sided information flow cancel each other
//				// We don't expect mixed or neutral articles to have any impact on opinion
//				else{
//					vote <- vote;
//				}
//			
//			}
//			else {
//				// No media effect because the agent does not read any kind of newspaper
//			}
//			
//			
//			do update;
//		}

		// Alternative mechanism: Group pressure with opinion change (for sensitivity analysis)
		// This reflex implements the 'opinion-change' group pressure mechanism where
		// social influence can shift agents across Brexit stances (remain/leave/undecided).
		// To activate: Comment out 'reflex group_pressure_opinion_resistance' below and uncomment this reflex.
//		reflex group_pressure_opinion_change {
//			// if the agent think like its neighbours: Reinforcement of its prior opinion 
//			if (neighbours_think_alike = true) {
//				if (dominant_position = "remain") {
//					vote <- vote - agent_effect_rate;
//				}
//				else if (dominant_position = "leave") {
//					vote <- vote + agent_effect_rate;
//				}
//				// Dominant opinion undecided
//				else {
//					vote <- vote;
//				
//				}
//			}
//			// If the agent does not think like its neighbours: Weakening of its prior opinion
//			else if (neighbours_think_alike = false){
//				if (dominant_position = "remain") {
//					vote <- vote - agent_effect_rate;
//				}
//				else if (dominant_position = "leave"){
//					vote <- vote + agent_effect_rate;
//				}
//				
//				else {
//					// If the agent is pro-leave, the undecided group pressure will substract points to vote
//					if (vote > 0.55) {
//						vote <- vote - agent_effect_rate;
//					}
//					// If the agent is pro-remain, the undecided group pressure will add points to vote
//					else if (vote < 0.45){
//						vote <- vote + agent_effect_rate;
//					}
//				}
//			}
//			do update;
//		}
		
		
		reflex group_pressure_opinion_resistance {
			// if the agent think like its neighbours: Reinforcement of its prior opinion 
			if (neighbours_think_alike = true) {
				if (dominant_position = "remain") {
					vote <- max([vote - agent_effect_rate, 0.00]);
				}
				else if (dominant_position = "leave") {
					vote <- min([vote + agent_effect_rate, 1.00]);
				}
				// Dominant opinion undecided
				else {
					// No changes in opinion are modelled for this case
					vote <- vote;
				}
			}
			// If the agent does not think like its neighbours: Weakening of its prior opinion
			 if (neighbours_think_alike=false){
				if (dominant_position = "remain"){
					if (voter_type = "leave"){	
						vote <- max([vote - agent_effect_rate, 0.56]); 
						}
					else if (voter_type = "undecided"){
						vote <- max([vote - agent_effect_rate, 0.45]);
						}
					}
				else if (dominant_position = "leave"){
					if (voter_type = "remain"){	
						vote <- min([vote + agent_effect_rate, 0.44]); 
					}
					else if (voter_type = "undecided"){
						vote <- min([vote + agent_effect_rate, 0.55]);
					}
					
				}
				else {
					// If the dominant position is undecided makes the agent doubtful, weakens his opinion
					if (voter_type = "remain"){	
						vote <- min([vote + agent_effect_rate, 0.44]); 
					}
					else if (voter_type = "leave"){
						vote <- max([vote - agent_effect_rate, 0.56]);
					}
				}
			}
			do update;
		}

		action update {
			if vote > 0.55 with_precision 3 {
				agent_color <- rgb(255, 255 * (1 - (vote - 0.5) * 2), 255 * (1 - (vote - 0.5) * 2));
				voter_type <- "leave";
			} else if vote < 0.45 with_precision 3 {
				agent_color <- rgb(255 * vote * 2, 255 * vote * 2, 255);
				voter_type <- "remain";
			} else {
				agent_color <- rgb(255, 255, 255);
				voter_type <- "undecided";
			}
	
		}
		
	aspect default {
		draw circle(1) color: agent_color border: agent_border;
		draw string(the_graph degree_of self) color: #black size: 4 at: {self.location.x - 1, self.location.y - 2};
	} }

experiment campaign type: gui {

	// Output file saving (COMMENTED OUT - SEE INSTRUCTIONS BELOW) -------------
	//
	// SIMULATION DATA USED IN THE PAPER:
	// All 288 simulation output files are provided in:
	//   data/simulation_data/
	// These files were generated using the parameter combinations described in Table 2.
	//
	// TO RUN NEW SIMULATIONS AND SAVE OUTPUT:
	// 1. Uncomment the "reflex save_full" block below
	// 2. Create output directory:
	//    - If GAMA workspace = replication/, create: replication/output/
	//    - Or use absolute path in the save statement
	// 3. Update the filename to match your parameter configuration (see naming convention below)
	// 4. Update parameters: homogeneous_limit, similarity_limit, and active reflexes (media/group_pressure)
	//
	// FILE NAMING CONVENTION:
	// Format: [prototype]_[media]_[network]_[pressure]_h[homogeneity]_s[similarity].csv
	//
	// [prototype]: c = contested, l = leave, r = remain
	// [media]:     d = direct, i = mediated (indirect)
	// [network]:   sw = small-world
	// [pressure]:  oc = opinion-change, or = opinion-resistance, off = no group pressure
	// [homogeneity]: homogeneous_limit value (e.g., h0.0, h0.4, h0.7, h1.0)
	// [similarity]:  similarity_limit value (e.g., s0.0, s0.3, s0.5, s1.0)
	//
	// Example: l_i_sw_or_h0.0_s0.0.csv
	//   = Leave prototype, mediated media, small-world, opinion-resistance, h=0.0, s=0.0

//	reflex save_full {
//		ask node_agent {
//			// Save all timesteps for all agents (full simulation trajectory)
//			// IMPORTANT: Update filename below to match current parameter configuration
//			save [name, vote, voter_type,agent_readership,neighbours_think_alike,homogeneous_network,dominant_position] to: "output/l_i_sw_or_h0.0_s0.0.csv" format:"csv" rewrite: false;
//		}
//
//	}
	
//	reflex save_last when: time > days {
//		ask node_agent {
//			// save the final time of the simulation, what we would expect people to vote after the referendum capign
//			//save [name, vote, voter_type,agent_readership,neighbours_think_alike,homogeneous_network,dominant_position] to: "../full_results/l_d_sw_off_h0.4_s0.5.csv" format:"csv" rewrite: false;
//		}
//		
//	}
	
	// To choose the layout in the experiment 
	user_command "Layout graph" {
		ask world {
			do layout_graph;
		}

	}
	
	output {
		display map type: 2d {
			species edge_agent aspect: default;
			species node_agent aspect: default;
			
		}

	}

}

experiment Sobol type: batch keep_seed:true until:( time > 5000 ) {
	method sobol outputs:["voter_type"] sample:100 report:"Results/sobol.txt" results:"../results/L_sw_gp_Sobol.cs";
}

