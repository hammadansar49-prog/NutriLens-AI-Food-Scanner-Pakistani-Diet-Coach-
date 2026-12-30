# NutriLens: 40% work and the complete document

Source: `asim final okok.docx`. Part 1 only collects what the document itself says about the 40% stage. Part 2 is the whole document.

# PART 1: 40% work

## Statement in the document

At the time of writing, approximately 40% of the project has been completed. The requirements analysis, literature review and system design presented in Chapters 1 to 4 are complete, and the implementation of the core modules has started. The status of each work item is summarized in Table 4.2.

## Completed (Table 4.2)

| Work item | Status | Remarks |
| --- | --- | --- |
| Requirement analysis and literature review | Completed | Documented in Chapters 1, 2 and 3 |
| System design and modelling | Completed | Architecture, UML diagrams and ERD presented in this chapter |
| High-fidelity interface prototype | Completed | Screen designs shown in Figure 4.2 to Figure 4.5 |
| Development environment setup | Completed | Flutter, Node.js, Python and database environments configured |

## In progress (Table 4.2)

| Work item | Status | Remarks |
| --- | --- | --- |
| Mobile application (authentication, profile and camera screens) | In progress | Core screens under development in Flutter |
| Backend API and database schema | In progress | Authentication and user profile services under development |
| Pakistani food image dataset | In progress | Image collection, labeling and pre-processing |
| Localized nutrition database | In progress | Compilation of nutrient values for supported food items |

## Planned (Table 4.2)

| Work item | Status | Remarks |
| --- | --- | --- |
| CNN model training and evaluation | Planned | To begin once the dataset is prepared |
| Portion estimation and nutrition analysis | Planned | To be integrated with the recognition service |
| Recommendation engine and alerts | Planned | Rule design based on the user profile and intake history |
| Insights, testing and deployment | Planned | To be completed in the final phase |

## Next sprints

The remaining work will be completed in subsequent sprints, following the Agile process model. The next sprints focus on completing the dataset and the core application screens, training and evaluating the CNN model, and integrating the recognition service with the backend.

## Functional requirements behind the in-progress items (Table 3.3)

| ID | Functional requirement | Module |
| --- | --- | --- |
| FR-01 | The system shall allow a new user to register an account using an email address and password. | User Profile |
| FR-02 | The system shall allow a registered user to log in and log out securely. | User Profile |
| FR-03 | The system shall allow the user to create and update a health profile containing age, gender, height, weight, health conditions, dietary preferences and goal. | User Profile |
| FR-04 | The system shall allow the user to capture a food image using the smartphone camera or select an image from the gallery. | Image Acquisition |

## Table 3.4: Register Account use case

| Use Case ID | UC-01 |
| --- | --- |
| Use Case Name | Register Account |
| Actor | User |
| Description | A new user creates a NutriLens account. |
| Pre-condition | The application is installed and the device is connected to the<br>internet. |
| Main Flow | The user opens the application and selects Sign Up.<br>The user enters a name, email address and password.<br>The system validates the input.<br>The system creates the account and stores the user record.<br>The system directs the user to the health profile setup screen. |
| Alternative Flow | 3a. If the email address is already registered or the input is invalid, the<br>system displays an error message and requests correction. |
| Post-condition | A new user account exists in the system. |

## Table 3.5: Log In use case

| Use Case ID | UC-02 |
| --- | --- |
| Use Case Name | Log In |
| Actor | User |
| Description | A registered user signs in to access the application. |
| Pre-condition | The user has a registered account. |
| Main Flow | The user enters an email address and password.<br>The system verifies the credentials.<br>The system opens the home dashboard. |
| Alternative Flow | 2a. If the credentials are incorrect, the system displays an error message and allows the user to retry or reset the password. |
| Post-condition | The user is authenticated and a session is active. |

## Table 3.6: Manage Health Profile use case

| Use Case ID | UC-03 |
| --- | --- |
| Use Case Name | Manage Health Profile |
| Actor | User |
| Description | The user creates or updates personal and health information used for personalization. |
| Pre-condition | The user is logged in. |
| Main Flow | The user opens the profile screen.<br>The user enters or edits age, gender, height, weight, health conditions, dietary preferences and goal.<br>The user saves the profile.<br>The system validates and stores the profile and recalculates the daily calorie target. |
| Alternative Flow | 4a. If a value is missing or out of range, the system highlights the<br>field and requests correction. |
| Post-condition | The updated profile is stored and used by the recommendation engine and alert system. |

## Table 3.7: Capture/Upload Food Image use case

| Use Case ID | UC-04 |
| --- | --- |
| Use Case Name | Capture/Upload Food Image |
| Actor | User |
| Description | The user captures a photograph of a meal or selects one from the<br>gallery for recognition. |
| Pre-condition | The user is logged in and has granted camera or gallery permission. |
| Main Flow | The user selects Scan Food.<br>The system opens the camera view with framing guidance.<br>The user captures the image.<br>The user confirms the image.<br>The system uploads the image and invokes Recognize Food Item (UC-05). |
| Alternative Flow | 3a. The user selects an existing image from the gallery. 4a. If the image is blurred or unclear, the user retakes it. |
| Post-condition | The food image is submitted for recognition. |

## Database entities (Table 3.17)

| Entity | Purpose and key attributes |
| --- | --- |
| User | Stores account information: user ID, name, email and password hash |
| Health Profile | Stores personalization data: age, gender, height, weight, health conditions, dietary preferences and goal |
| Food Item | Localized nutrition database: name, category, standard portion and nutrient values per 100 g |
| Food Image | Stores captured images with the predicted label and confidence score |
| Meal Log | Represents a user's log for a particular date with total calories |
| Meal Entry | Stores an individual logged item: meal type, portion, calories and macronutrients |
| Recommendation | Stores personalized suggestions generated for the user |
| Alert | Stores detected risks: type, message, severity and read status |

## Dataset requirement

In addition to the operational database, the project requires a labeled dataset of Pakistani food images for training and evaluating the CNN model. The dataset must contain sufficient and varied images for each supported food class, captured under different lighting conditions, angles and serving styles.

## Nutrition database

A food composition database stores the nutrient content of foods, usually per 100 g of the edible portion. The USDA FoodData Central database is one of the most comprehensive international sources of such data [22]. For Pakistani foods, the Food Composition Table for Pakistan provides nutrient values for locally consumed foods [23]. NutriLens maps each recognized food item to an entry in a localized nutrition database compiled from these sources, and scales the nutrient values according to the estimated portion size.

## Figure 4.2: High-fidelity prototype of the login and health profile screens

![Figure 4.2: High-fidelity prototype of the login and health profile screens](document-figures/image8.jpeg)

## Figure 4.3: High-fidelity prototype of the home dashboard and food scanning screens

![Figure 4.3: High-fidelity prototype of the home dashboard and food scanning screens](document-figures/image9.jpeg)

## Figure 4.12: Entity relationship diagram of NutriLens

![Figure 4.12: Entity relationship diagram of NutriLens](document-figures/image18.jpeg)

# PART 2: Complete document

NUTRI LENS

(AI Food Scanner & Pakistani Diet Coach)

![image1.jpeg](document-figures/image1.jpeg)

Muhammad Taha MTN-FL-192 Muhammad Asim Chaudhry MTN-FL-191

Muhammad Bilal Gul MTN-FL-171

Supervised By

Syeda Kainat Zahra

Submitted for the partial fulfillment of BS Information Technology degree to the Faculty of Engineering & CS

NATIONAL UNIVERSITY OF MODERN LANGUAGES MULTAN CAMPUS

November, 2026

ABSTRACT

Nutri Lens (AI Food Scanner & Pakistani Diet Coach) is a project focused on making nutrition guidance more relevant to everyday food choices in Pakistan. It is intended to help users understand the food they are considering and make informed dietary decisions. Many nutrition applications are designed around broad food catalogues and general meal plans; Nutri Lens centers its purpose on Pakistani eating habits and familiar local dishes.

The project brings together the idea of an AI-assisted food scanner and a diet-coaching experience tailored to Pakistani users. A user can use the food-scanning concept to seek information about a meal, while the coaching component is intended to present practical guidance in a locally meaningful context. The project is organized around connecting food identification with nutrition awareness and personalized dietary choices, with the aim of making the information easier to apply to daily meals.

Nutri Lens aims to support healthier, more informed food decisions by combining food recognition with culturally relevant nutrition guidance. Its value will depend on how accurately it can recognize foods and how useful users find its recommendations. The system should therefore be evaluated with representative Pakistani dishes and user feedback, and its outputs should be checked for clarity and consistency. These evaluations will help assess whether the project meets its goal of offering accessible nutrition support for Pakistani food choices.

CERTIFICATE

Dated:

Final-Approval

It is certified that the project report titled “NUTRI LENS (AI FOOD SCANNER & PAKISTANI DIET COACH)” submitted by Muhammad Taha, Muhammad Asim Chaudhary, and Muhammad Bilal Gul for the partial fulfillment of the requirements of the Bachelor of Science in Information Technology degree is approved.

COMMITTEE

Dr. Rao Kashif

HoD Signature:

Mustajeeb ur Rehman

Program Coordinator IT Signature:

Shahzaib Shoukat

FYP Coordinator IT Signature:

Syeda Kainat Zahra

Supervisor Signature:

DECLARATION

We hereby declare that our dissertation is entirely our work and genuine/original. We understand that in case of discovery of any plagiarism at any stage, our group will be assigned an F (FAIL) grade and it may result in withdrawal of our Bachelor’s degree.

GROUP MEMBERS SIGNATURES
- Muhammad Taha

Signature:
- Muhammad Asim Chaudhary

Signature:
- Muhammad Bilal Gul

Signature:

TABLE OF CONTENTS

Chapter

Chapter 1: Introduction 6
- Introduction 6
- Background of the Study 6
- Current Issues in Dietary Tracking 7
- Proposed Solution 7
- Motivation 8
- Alignment with the Sustainable Development Goals 9
- Problem Statement 9
- Goals and Objectives 10
- Expected Benefits 10
- Scope of the Study 11
- In Scope 11
- Limitations 11
- Applications 12
- Process Model 12
- Nature of the Project: AI-Based Mobile Application 13
- Overview/Organization of the Report 14

Chapter 2: Background and Existing Work 15
- Introduction 15
- Explanation of Important Constructs of the Application Domain 15
- Dietary Assessment and Food Logging 15
- Macronutrients and Energy Intake 16
- Characteristics of Pakistani Cuisine 16
- Image-Based Food Recognition 17
- Convolutional Neural Networks 17
- Transfer Learning and Mobile-Oriented Architectures 17
- Portion Size Estimation 18
- Food Composition Databases 18
- Personalized Recommendations and Health Alerts 18
- Existing Studies/Systems 18
- MyFitnessPal 18
- Google Fit 19
- Food-101 and CNN-Based Food Classification Studies 19
- UEC-Food256 and VireoFood-172 19
- Im2Calories 19
- NutriNet 20
- Calorie Measurement from Food Images 20
- Reviews of Food Classification and Volume Estimation 20
- Comparison of Existing Systems 20
- Identified Research Gap 21
- Summary 22

Chapter 3: Requirements Specification 23
- Introduction 23
- Interface Requirements 23
- Hardware Interface Requirements 23
- Software Interface Requirements 24
- Functional Requirements 25
- Use Case Model 26
- Use Cases 27
- Use Case 1: Register Account 27
- Use Case 2: Log In 27
- Use Case 3: Manage Health Profile 28
- Use Case 4: Capture/Upload Food Image 28
- Use Case 5: Recognize Food Item 29
- Use Case 6: Adjust Portion Size 29
- Use Case 7: View Nutritional Information 30
- Use Case 8: Log Meal in Daily Log 30
- Use Case 9: View Diet History and Insights 31
- Use Case 10: View Personalized Recommendations 31
- Use Case 11: Receive Health Alerts 32
- Non-Functional Requirements 32
- Performance 32
- Reliability 32
- Security 33
- Usability 33
- Consistency and Maintainability 33
- Portability 33
- Resource Requirements 33
- Equipment (Hardware and Software Tools) 33
- Funds 34
- Human Effort 34
- Database Requirements 35
- Project Feasibility 36
- Technical Feasibility 36
- Operational Feasibility 36
- Legal and Ethical Feasibility 36
- Summary 37

Chapter 4: System Modelling 38
- Introduction 38
- System Design 38
- Design Approach 39
- Interface Design 40
- High Fidelity Prototype 40
- 4+1 View Model of Architecture 43
- Logical View 44
- Process View 44
- Development View 47
- Physical View 47
- Entity Relationship Diagram 48
- Current Development Status 49
- Summary 50

References 51

LIST OF FIGURES

Figure and Caption

**Figure 1.1: Overview of the proposed NutriLens system**

Figure 1.2: Agile iterative development process adopted for NutriLens Figure 2.1: General pipeline of image-based dietary assessment Figure 2.2: Typical CNN architecture for food image classification Figure 3.1: Use case diagram of NutriLens

**Figure 4.1: System architecture of NutriLens**

**Figure 4.2: High-fidelity prototype of the login and health profile screens**

Figure 4.3: High-fidelity prototype of the home dashboard and food scanning screens Figure 4.4: High-fidelity prototype of the recognition result and daily log screens Figure 4.5: High-fidelity prototype of the insights and diet coach screens

**Figure 4.6: Class diagram of NutriLens**

**Figure 4.7: Activity diagram for scanning and logging a meal**

**Figure 4.8: Sequence diagram for food recognition and meal logging Figure 4.9: State diagram of a food scan**

**Figure 4.10: Component diagram of NutriLens Figure 4.11: Deployment diagram of NutriLens Figure 4.12: Entity relationship diagram of NutriLens**

LIST OF TABLES

Table and Caption

**Table 1.1: Mapping of identified issues to the proposed solution**

**Table 1.2: Contribution of NutriLens to the Sustainable Development Goals Table 2.1: Macronutrients and their general energy conversion factors**

**Table 2.2: Comparison of existing systems with the proposed NutriLens system Table 3.1: Hardware interface requirements**

**Table 3.2: Software interface requirements Table 3.3: Functional requirements of NutriLens Table 3.4: Register Account use case**

**Table 3.5: Log In use case**

**Table 3.6: Manage Health Profile use case Table 3.7: Capture/Upload Food Image use case Table 3.8: Recognize Food Item use case**

**Table 3.9: Adjust Portion Size use case**

**Table 3.10: View Nutritional Information use case Table 3.11: Log Meal in Daily Log use case**

**Table 3.12: View Diet History and Insights use case**

**Table 3.13: View Personalized Recommendations use case Table 3.14: Receive Health Alerts use case**

**Table 3.15: Hardware and software tools with justification Table 3.16: Work breakdown of the project**

**Table 3.17: Main data entities of NutriLens**

**Table 4.1: Views of the 4+1 model and the corresponding NutriLens diagrams Table 4.2: Current development status of NutriLe**

CHAPTER 1

INTRODUCTION

#### Introduction

Artificial intelligence (AI) has become an integral part of modern healthcare and lifestyle management, changing the way individuals monitor and improve their daily habits. Among the many digital health solutions available today, dietary tracking applications have gained widespread popularity because of growing awareness about health, fitness and the prevention of diet-related diseases. A balanced diet is recognized as one of the key factors in protecting against malnutrition and non-communicable diseases such as diabetes, heart disease and stroke [1].

This report presents NutriLens (AI Food Scanner and Pakistani Diet Coach), an intelligent mobile application that uses AI-based image recognition to identify Pakistani food items from photographs, estimate portion sizes, calculate nutritional values and provide personalized dietary recommendations and health alerts. The system aims to bridge the gap between modern technology and local dietary needs by offering a convenient and culturally relevant dietary tracking solution for Pakistani users.

##### Background of the Study

Applications such as MyFitnessPal and Google Fit provide users with tools to monitor calorie intake, physical activity and overall wellness [2], [3]. However, these applications are largely designed around Western dietary patterns and do not adequately represent regional cuisines such as Pakistani food. Pakistani meals are typically complex, consisting of multiple ingredients, different cooking methods and varying quantities of oil and spices. Dishes such as biryani, daal and roti are prepared in many regional and household variations, which makes it difficult for generic applications to estimate their nutritional values accurately.

Moreover, traditional calorie tracking relies heavily on manual input, which is time-consuming and prone to human error. Users frequently lose motivation because of the repetitive effort required to search for and log every meal. Advances in deep learning, particularly Convolutional Neural Networks (CNNs), have made it possible to recognize food items automatically from images and to extract meaningful dietary information from them [4], [5]. These developments provide the technical foundation for an automated, image-based dietary tracking system tailored to Pakistani cuisine.

##### Current Issues in Dietary Tracking

Despite the availability of numerous health and fitness applications, several critical issues remain unresolved for Pakistani users:
- Lack of localization: Existing applications do not include comprehensive Pakistani food databases, which results in inaccurate or missing nutritional data.
- Manual data entry: Users are required to enter food items manually, leading to inconvenience and reduced engagement.
- Inaccurate nutritional estimation: Generic databases fail to account for variations in cooking styles, portion sizes and ingredients.
- Limited personalization: Most systems do not adapt their recommendations to individual health conditions or dietary patterns.
- Absence of intelligent alerts: Users are not warned about unhealthy eating trends or risks related to chronic diseases.

These challenges highlight the need for an automated, intelligent and localized dietary tracking system.

##### Proposed Solution

To address the identified problems, this project proposes NutriLens, an AI-powered mobile application designed specifically for Pakistani users. The system will:
- capture food images using a smartphone camera;
- apply deep learning techniques to identify food items;
- estimate portion size using a hybrid approach that combines AI prediction with user input;
- calculate nutritional values, including calories, proteins, fats and carbohydrates;
- maintain a daily dietary log for each user;
- provide personalized diet recommendations based on user behavior; and
- generate alerts for unhealthy eating patterns and related health risks.

Figure 1.1 presents an overview of the proposed system and the interaction between its seven modules. The output of each processing stage becomes the input of the next stage, while the user profile supports the recommendation engine and the alert system.

![image2.jpeg](document-figures/image2.jpeg)

**Figure 1.1: Overview of the proposed NutriLens system**

The relationship between the current issues identified above and the corresponding features of the proposed solution is summarized in Table 1.1.

**Table 1.1: Mapping of identified issues to the proposed solution**

| Identified issue | NutriLens feature that addresses it |
| --- | --- |
| Lack of localization | Localized nutrition database and a CNN model trained on<br>Pakistani dishes |
| Manual data entry | Automatic food recognition from a smartphone image |
| Inaccurate nutritional estimation | Hybrid portion estimation (AI prediction confirmed or adjusted<br>by the user) mapped to local nutrient values |
| Limited personalization | User profile (age, weight, health conditions, dietary preferences<br>and goals) used by the recommendation engine |
| Absence of intelligent alerts | Alert and notification system that monitors the daily log for<br>unhealthy patterns |

#### Motivation

The motivation for this project arises from the gap between the rapid progress of AI-based food recognition and the limited availability of such technology for South Asian, and particularly Pakistani, cuisine. Most public food image datasets and commercial applications focus on Western, Japanese or Chinese dishes [6], [7], [8]. As a result, Pakistani users either receive inaccurate estimates or must abandon automated features and fall back on manual logging.

At the same time, smartphones with good-quality cameras are now widely used, which makes image-based dietary assessment practical for everyday use. A system that recognizes local dishes, adapts to local portion sizes and provides guidance in the context of conditions such as diabetes and hypertension can encourage consistent dietary tracking and support healthier lifestyle choices. The project therefore combines a technical motivation, namely applying deep learning to an under-represented cuisine, with a social motivation, namely promoting dietary awareness and disease prevention.

##### Alignment with the Sustainable Development Goals

The proposed system contributes to the United Nations Sustainable Development Goals (SDGs) [9], as summarized in Table 1.2.

**Table 1.2: Contribution of NutriLens to the Sustainable Development Goals**

| Sustainable Development Goal | Contribution of NutriLens |
| --- | --- |
| SDG 3: Good Health and Well-being | Promotes healthy eating and the prevention of diet-related diseases |
| SDG 9: Industry, Innovation and Infrastructure | Encourages technological innovation by applying AI to a local health<br>Problem |
| SDG 12: Responsible Consumption and Production | Supports mindful food consumption through intake monitoring and<br>Feedback |

#### Problem Statement

Existing dietary tracking systems lack the capability to accurately recognize and analyze Pakistani food items using automated techniques, which results in inefficient tracking and limited usability for local users.

In addition to this primary problem, the following secondary problems are addressed:
- Difficulty in identifying complex mixed dishes using conventional methods.
- Lack of reliable portion size estimation techniques.
- Absence of intelligent systems for detecting unhealthy eating patterns.
- Limited support for users with specific health conditions such as diabetes and hypertension.

#### Goals and Objectives

The overall goal of this project is to develop an AI-powered mobile application that automates dietary tracking for Pakistani users and provides personalized, health-aware dietary guidance. The specific objectives of the project are:
- To develop a cross-platform mobile application that captures food images using the smartphone camera.
- To design and train a CNN-based model for recognizing Pakistani dishes from food images.
- To create a localized nutrition database containing the nutritional values of Pakistani food items.
- To estimate portion size through a hybrid approach that combines AI prediction with user input.
- To calculate the nutritional content of each meal, including calories, proteins, fats and carbohydrates, and to maintain a daily dietary log.
- To provide personalized diet recommendations based on the user's profile, goals and eating behavior.
- To detect unhealthy eating patterns and generate alerts, particularly for users with conditions such as diabetes and hypertension.
- To present the user's dietary history through visual insights such as graphs and trends.

##### Expected Benefits

On successful completion, the proposed system is expected to provide the following benefits:
- Automated food recognition: AI-based image recognition reduces user effort and improves efficiency compared with manual logging.
- Localization for Pakistani cuisine: Local dishes such as biryani, daal and roti are supported, giving more relevant results.
- Time saving and ease of use: Simplified tracking improves the user experience and encourages consistent use.
- Personalized diet recommendations: Suggestions are tailored to individual goals (for example, weight loss or muscle gain) and health conditions.
- Health monitoring and alerts: Unhealthy eating patterns are identified and reported, helping users manage risks related to diabetes and hypertension.
- Data-driven insights: A history of intake is maintained and presented as graphs and trends, enabling a better understanding of dietary behavior over time.

#### Scope of the Study

##### In Scope

The scope of this project includes:
- development of a mobile application for food recognition;
- implementation of a CNN-based model for identifying Pakistani dishes;
- creation of a localized nutrition database;
- integration of meal tracking, recommendation and alert features; and
- development of the supporting backend services and database.

##### Limitations

The following limitations are acknowledged within the scope of the project:
- Dependency on dataset quality: Recognition accuracy depends heavily on the quality and size of the training dataset; limited or biased data can reduce performance.
- Portion size estimation challenges: Estimating portion size from a single image is inherently difficult, because camera angle, lighting and plate size affect accuracy.
- Variability in cooking methods: The same dish can have different calorie values depending on its ingredients and cooking style (for example, the quantity of oil), which makes precise estimation challenging.
- Limited initial coverage: In the early stages the system will support only a limited number of food items, which may restrict usability.
- Dependence on internet connectivity: Because the system relies on server-side processing, it may not function effectively without an internet connection.
- Not a medical diagnostic tool: The system provides general dietary guidance and is not a substitute for professional medical advice.

##### Applications

The proposed system can be applied in the following areas:
- Personal health and fitness: Individuals can monitor daily calorie intake, maintain a balanced diet and work towards goals such as weight loss or muscle gain.
- Disease management: Patients with diabetes, hypertension or obesity can track their dietary habits and receive alerts to avoid harmful consumption.
- Healthcare support: The application can assist doctors and nutritionists in monitoring patients' diets.
- Education: Students and other individuals can learn about nutrition, calorie values and healthy eating through interactive insights.
- Public health awareness: Government bodies and organizations can use such systems to promote healthy lifestyles.
- Fitness and wellness industry: Gyms, trainers and diet consultants can recommend the application to clients for better tracking and personalized diet planning.

#### Process Model

The project follows the Agile process model, implemented through short, iterative development cycles (sprints) inspired by the Scrum framework [10], [11]. In each sprint, a prioritized subset of requirements is analyzed, designed, implemented, tested and reviewed, and a working increment of the system is produced. The cycle followed in each sprint is shown in Figure 1.2.

![image3.jpeg](document-figures/image3.jpeg)

**Figure 1.2: Agile iterative development process adopted for NutriLens**

The Agile model was selected for the following reasons:
- Evolving AI component: The performance of the food recognition model can only be established through repeated cycles of data collection, training and evaluation, which suits an iterative process.
- Modular system: NutriLens consists of seven loosely coupled modules that can be developed and delivered incrementally.
- Continuous feedback: Regular reviews with the project supervisor allow requirements and design decisions to be refined throughout development.
- Risk reduction: High-risk components, such as dataset preparation and model training, can be started early and monitored in every sprint.
- Fixed academic timeline: Incremental delivery ensures that a working system is available at each evaluation milestone of the final year project.

#### Nature of the Project: AI-Based Mobile Application

NutriLens is an AI-based mobile application that integrates artificial intelligence, mobile computing and nutritional science. Its nature can be described in three dimensions:
- Mobile application: The front end is a cross-platform mobile application developed with Flutter for Android and iOS devices. The smartphone camera serves as the primary input device.
- Artificial intelligence and deep learning: A CNN model, developed in Python using TensorFlow or PyTorch, classifies food images into Pakistani food categories.
- Data-driven health application: A backend developed with Node.js, supported by a Firebase or MongoDB database, stores user profiles, meal logs and nutritional data, and applies rules for generating recommendations and alerts.

The project is therefore a combination of research (dataset preparation and model development) and software engineering (design and development of a complete mobile system).

#### Overview/Organization of the Report

The remainder of this report is organized as follows:
- Chapter 2 (Background and Existing Work) explains the important concepts of the application domain, reviews existing studies and systems related to food recognition and dietary tracking, and compares them with the proposed system.
- Chapter 3 (Requirements Specification) describes the interface, functional and non-functional requirements of NutriLens, presents the use case model with detailed use case descriptions, and discusses resource requirements, database requirements and project feasibility.
- Chapter 4 (System Modelling) presents the system design, the adopted design approach, the high-fidelity interface prototype, the 4+1 view model of the architecture and the entity relationship diagram, and reports the current development status of the project.

The subsequent chapters, covering implementation, testing and validation, and the conclusion, will be completed in the next phase of the project.

CHAPTER 2

BACKGROUND AND EXISTING WORK

#### Introduction

This chapter provides the background knowledge required to understand the NutriLens system and reviews existing work in food recognition and dietary tracking. Section 2.2 explains the important constructs of the application domain, including dietary assessment, macronutrients, the characteristics of Pakistani cuisine, deep learning for food recognition, portion estimation, food composition databases and personalized recommendations. Section

2.3 reviews existing applications and research studies, and Section 2.4 compares them with the proposed system to identify the research gap that NutriLens addresses.

#### Explanation of Important Constructs of the Application Domain

##### Dietary Assessment and Food Logging

Dietary assessment is the process of measuring what and how much a person eats in order to evaluate their nutrient intake. Conventional methods include food diaries, 24-hour recalls and food frequency questionnaires, all of which depend on the memory, effort and honesty of the individual. Mobile food logging applications digitize the food diary, but most still require users to search for each food item and enter its quantity manually. Image-based dietary assessment aims to reduce this burden by inferring the food type and quantity from a photograph of the meal [12], [5]. The general pipeline of an image-based dietary assessment system is shown in Figure 2.1.

![image4.jpeg](document-figures/image4.jpeg)

**Figure 2.1: General pipeline of image-based dietary assessment**

##### Macronutrients and Energy Intake

The energy content of food is derived mainly from three macronutrients: carbohydrates, proteins and fats. Nutrition labels and food composition tables commonly calculate energy using general conversion factors, often referred to as Atwater factors [13]. These factors, listed in Table 2.1, are used by NutriLens to compute the energy content of a meal from its macronutrient composition.

**Table 2.1: Macronutrients and their general energy conversion factors**

| Macronutrient | Energy (kcal per gram) | Main role in the diet |
| --- | --- | --- |
| Carbohydrate | 4 | Primary source of energy |
| Protein | 4 | Growth and repair of body tissues |
| Fat | 9 | Concentrated energy store;<br>absorption of fat-soluble<br>vitamins |

A person's daily energy requirement depends on factors such as age, sex, body weight, height and physical activity. Predictive equations such as the Mifflin–St Jeor equation estimate resting energy expenditure from these parameters [14]. Such an estimate can serve as the basis for a personalized daily calorie target, against which the logged intake is compared.

##### Characteristics of Pakistani Cuisine

Pakistani cuisine poses specific challenges for automated dietary assessment. Many dishes, such as biryani, nihari and various curries, are mixed dishes in which several ingredients are cooked together and are not visually separable. Staple foods such as roti, naan and paratha vary in size and fat content, and the quantity of oil or ghee used in cooking differs considerably between households and regions. Dishes are frequently served on shared platters rather than in standardized individual portions. These characteristics make recognition and nutrient estimation more difficult than for cuisines with clearly separated components, and they motivate the use of a localized dataset, a localized nutrition database and user input for portion confirmation.

##### Image-Based Food Recognition

Food recognition is a fine-grained image classification problem. Food items belonging to different classes can look very similar (for example, different types of curry), while items of

the same class can look very different depending on preparation and presentation. Early approaches relied on hand-crafted features, such as color, texture and shape, combined with traditional classifiers. The Food-101 study, for example, mined discriminative image regions using random forests and introduced a benchmark dataset of 101 food categories [6]. Since then, deep learning has become the dominant approach for food recognition [5].

##### Convolutional Neural Networks

A Convolutional Neural Network (CNN) is a deep learning architecture designed for grid-structured data such as images [4]. As shown in Figure 2.2, a CNN consists of convolutional layers that learn local visual features, activation functions such as ReLU that introduce non-linearity, pooling layers that reduce spatial resolution, and fully connected layers followed by a softmax layer that outputs a probability for each class. The success of deep CNNs in large-scale image classification [15] and the introduction of deeper architectures with residual connections [16] have led to their widespread use in food recognition.

![image5.jpeg](document-figures/image5.jpeg)

**Figure 2.2: Typical CNN architecture for food image classification**

##### Transfer Learning and Mobile-Oriented Architectures

Training a deep CNN from scratch requires a very large labeled dataset. Transfer learning addresses this problem by reusing a model pre-trained on a large generic dataset and fine-tuning it on a smaller domain-specific dataset [17]. This is particularly relevant to NutriLens, because no large public dataset of Pakistani dishes is available. Architectures such as MobileNetV2, which uses inverted residuals and linear bottlenecks [18], and EfficientNet, which scales network depth, width and resolution in a balanced manner [19], provide a good trade-off between accuracy and computational cost. They are therefore suitable candidates for the NutriLens recognition model.

##### Portion Size Estimation

Estimating the quantity of food from an image is considerably harder than recognizing the food. Reported approaches include the use of a reference object of known size in the image, geometric models of common food shapes, stereo or depth sensing and, more recently, depth prediction from a single image using neural networks [12], [20], [21]. Methods based on depth sensing often require specialized hardware. NutriLens therefore adopts a hybrid

approach in which the AI-based estimate is presented to the user as a default portion that the user confirms or adjusts (for example, by selecting a small, medium or large portion).

##### Food Composition Databases

A food composition database stores the nutrient content of foods, usually per 100 g of the edible portion. The USDA FoodData Central database is one of the most comprehensive international sources of such data [22]. For Pakistani foods, the Food Composition Table for Pakistan provides nutrient values for locally consumed foods [23]. NutriLens maps each recognized food item to an entry in a localized nutrition database compiled from these sources, and scales the nutrient values according to the estimated portion size.

##### Personalized Recommendations and Health Alerts

Personalized dietary recommendations use information about the individual, such as age, weight, health conditions, dietary preferences and goals, together with their recorded intake, to suggest suitable food choices. Health alerts notify the user when their intake deviates from recommended limits, such as exceeding the daily calorie target or repeatedly consuming high-fat meals. Such feedback is intended to support healthy eating behavior, while the final medical judgement remains with healthcare professionals.

#### Existing Studies/Systems

This section reviews existing applications and research studies that are related to the objectives of NutriLens.

##### MyFitnessPal

MyFitnessPal is a popular app for tracking calories and exercise [2]. Users log meals by searching foods or scanning barcodes to track calories and macronutrients. However, it relies on manual input and has limited support for Pakistani home-cooked dishes, reducing its accuracy and convenience for local users.

##### Google Fit

Google Fit is a health-tracking platform that focuses primarily on physical activity, such as steps, workouts and active minutes [3]. It does not provide detailed analysis of food intake or image-based food recognition. It is therefore complementary to, rather than a substitute for, a dietary tracking system such as NutriLens.

##### Food-101 and CNN-Based Food Classification Studies

Bossard et al. introduced the Food-101 dataset, containing 101 food categories with 101,000 images, and proposed a method that mines discriminative components using random forests [6]. Food-101 has since become a standard benchmark, and numerous studies have shown that CNNs classify food images with high accuracy on this dataset [5]. However, the dataset mainly represents Western dishes, and models trained on it do not cover the majority of Pakistani foods.

##### UEC-Food256 and VireoFood-172

Kawano and Yanai expanded a Japanese food image dataset into UEC-Food256, which contains 256 food categories, by leveraging existing categories and domain adaptation [7]. Chen and Ngo introduced VireoFood-172, a dataset of 172 Chinese food categories, and proposed a deep model that recognizes both the food category and its ingredients for recipe retrieval [8]. These studies demonstrate the importance of region-specific datasets and show that recognizing ingredients can help with complex mixed dishes. However, neither dataset represents Pakistani cuisine.

##### Im2Calories

Meyers et al. presented Im2Calories, a system that aims to build an automated mobile food diary [20]. The system combines CNN-based food recognition, segmentation of food regions and depth estimation from a single image in order to estimate food volume and calories. Im2Calories demonstrates the feasibility of an end-to-end pipeline from image to calories, but it targets restaurant meals and does not provide personalized recommendations or support for Pakistani food.

##### NutriNet

Mezgec and Koroušić Seljak proposed NutriNet, a deep CNN architecture for food and drink image recognition intended for dietary assessment [24]. The model was trained on images of 520 food and drink items and was integrated into a mobile application for dietary assessment. The work shows that a carefully designed CNN can support practical dietary assessment, but

it assigns a single label to each image, does not estimate portion size and was developed for a European context.

##### Calorie Measurement from Food Images

Pouladzadeh et al. proposed a smartphone-based method for measuring calories and nutrients from food images [21]. The method segments the food using color, texture and shape features, classifies each segment and estimates its area and volume using the user's thumb as a size reference. This study illustrates the use of a reference object for portion estimation, although it requires additional user action at the time of capture and relies on hand-crafted features.

##### Reviews of Food Classification and Volume Estimation

Lo et al. reviewed image-based food classification and volume estimation techniques for dietary assessment [12]. The review describes approaches based on stereo vision, depth cameras, model-based reconstruction and deep learning, and concludes that accurate volume estimation remains an open problem, particularly for methods that do not use specialized hardware. Min et al. similarly survey the broader field of food computing, including recognition, recommendation and health applications [5].

#### Comparison of Existing Systems

Table 2.2 compares the reviewed systems and studies with the proposed NutriLens system on the features that are central to the project objectives.

**Table 2.2: Comparison of existing systems with the proposed NutriLens system**

| System / Study | Image-based food recognition | Portion estimation | Pakistani cuisine support | Personalized recommendatio ns and alerts |
| --- | --- | --- | --- | --- |
| MyFitnessPal [2] | Limited; mainly manual search and barcode entry | Manual entry | Limited | Calorie goals; no condition-specific alerts |
| Google Fit [3] | No | No | No | Activity goals only |
| Food-101 study [6] | Yes (101<br>categories) | No | No | No |
| Chen and Ngo [8] | Yes (172 Chinese categories, ingredients) | No | No | No |
| Im2Calories [20] | Yes | Yes (single-image depth) | No | No |
| NutriNet [24] | Yes (520 food and drink items) | No | No | No |
| Pouladzadeh et al. [21] | Yes | Yes (thumb reference) | No | No |
| NutriLens (proposed) | Yes (CNN for Pakistani dishes) | Hybrid (AI and user input) | Yes | Yes |

##### Identified Research Gap

The review and comparison reveal the following gaps that NutriLens aims to address:
- lack of datasets and recognition models tailored to Pakistani cuisine;
- limited integration of AI-based food recognition with personalized dietary recommendations and health alerts; and
- absence of hybrid approaches that combine automation with user interaction to improve the accuracy of portion and nutrient estimation without specialized hardware.

#### Summary

This chapter explained the key concepts underlying NutriLens, including dietary assessment, macronutrient-based energy calculation, the characteristics of Pakistani cuisine, CNN-based food recognition, transfer learning, portion estimation, food composition databases and personalized feedback. Existing applications such as MyFitnessPal and Google Fit, as well as research systems such as Food-101-based classifiers, Im2Calories and NutriNet, were reviewed. The comparison showed that none of these systems combines automatic recognition of Pakistani dishes, hybrid portion estimation, a localized nutrition database and personalized recommendations and alerts in a single application. The next chapter specifies the requirements of the proposed system.

CHAPTER 3

REQUIREMENTS SPECIFICATION

#### Introduction

This chapter specifies the requirements of the NutriLens system. It describes the hardware and software interface requirements, the functional requirements, the use case model with detailed use case descriptions, and the non-functional requirements. It also covers resource requirements, database requirements and the feasibility of the project. The requirements are derived from the project objectives defined in Chapter 1 and the research gap identified in Chapter 2.

#### Interface Requirements

NutriLens consists of a mobile application, a backend application programming interface (API), an AI inference service and a database. The interface requirements define what is needed for these components to communicate with each other and with the user's device.

##### Hardware Interface Requirements

The hardware interface requirements of the system are listed in Table 3.1.

**Table 3.1: Hardware interface requirements**

| Hardware component | Requirement |
| --- | --- |
| Smartphone | Android or iOS smartphone capable of running the NutriLens application |
| Camera | Built-in smartphone camera for capturing food images |
| Network interface | Wi-Fi or mobile data connection for communicating with the backend services |
| Device storage | Sufficient storage for the application and temporarily captured images |
| Development system | Computer with a minimum of 8 GB RAM and an Intel Core i5 processor or above for development and model training |
| Server | Server or cloud instance capable of hosting the backend API, the AI inference service and the database |

##### Software Interface Requirements

The software interface requirements of the system are listed in Table 3.2.

**Table 3.2: Software interface requirements**

| Software component | Requirement |  |
| --- | --- | --- |
| Mobile operating system | Android or iOS |  |
| Mobile application framework | Flutter, for cross-platform mobile development |  |
| Camera interface | Access to the device camera and photo gallery through Flutter plugins, subject to user permission |  |
| Backend | Node.js runtime exposing a RESTful API over HTTPS with JSON data exchange |  |
| AI service | Python with TensorFlow or PyTorch for training and serving the CNN model |  |
| Database | Firebase or MongoDB for user data, meal logs and the nutrition database |  |
| Development environment | Visual Studio Code as the integrated development environment |  |

#### Functional Requirements

The functional requirements of NutriLens are listed in Table 3.3. Each requirement is assigned a unique identifier and is traced to the module that implements it.

**Table 3.3: Functional requirements of NutriLens**

| ID | Functional requirement | Module |
| --- | --- | --- |
| FR-01 | The system shall allow a new user to register an account using an email address and password. | User Profile |
| FR-02 | The system shall allow a registered user to log in and log out securely. | User Profile |
| FR-03 | The system shall allow the user to create and update a health profile containing age, gender, height, weight, health conditions, dietary preferences and goal. | User Profile |
| FR-04 | The system shall allow the user to capture a food image using the smartphone camera or select an image from the gallery. | Image Acquisition |
| FR-05 | The system shall send the captured image to the recognition service and identify the food item using a CNN model. | Food Recognition |
| FR-06 | The system shall display the recognized food item along with a confidence score. | Food Recognition |
| FR-07 | The system shall allow the user to correct the recognized food item by selecting the correct item from a list. | Food Recognition |
| FR-08 | The system shall propose a default portion size and allow the user to confirm or adjust it. | Portion Size Estimation |
| FR-09 | The system shall calculate calories, proteins, carbohydrates and fats for the selected food item and portion. | Nutrition Analysis |
| FR-10 | The system shall save confirmed meals to the user's daily log under a meal type (breakfast, lunch, dinner or snack). | Nutrition Analysis |
| FR-11 | The system shall display daily totals of calories and macronutrients against the user's daily target. | Nutrition Analysis |
| FR-12 | The system shall display the user's dietary history as graphs and trends. | Nutrition Analysis |
| FR-13 | The system shall generate personalized diet recommendations based on the user's profile and intake history. | Recommendation Engine |
| FR-14 | The system shall detect unhealthy eating patterns, such as exceeding the calorie target or recommended fat intake. | Alert and Notification |
| FR-15 | The system shall notify the user of detected risks through in-app alerts and notifications. | Alert and Notification |

#### Use Case Model

The use case model of NutriLens is shown in Figure 3.1. The primary actor is the User, who interacts with the application to manage their profile, scan and log meals, and view insights, recommendations and alerts. The Food Recognition Model is a secondary system actor that performs the classification of food images. The use case Capture/Upload Food Image includes Recognize Food Item, and Correct Recognized Food Item extends Recognize Food Item when the recognition result is incorrect or has low confidence.

![image6.jpeg](document-figures/image6.jpeg)

**Figure 3.1: Use case diagram of NutriLens**

#### Use Cases

This section provides the detailed description of each use case shown in Figure 3.1.

##### Use Case 1: Register Account

**Table 3.4: Register Account use case**

| Use Case ID | UC-01 |
| --- | --- |
| Use Case Name | Register Account |
| Actor | User |
| Description | A new user creates a NutriLens account. |
| Pre-condition | The application is installed and the device is connected to the<br>internet. |
| Main Flow | The user opens the application and selects Sign Up.<br>The user enters a name, email address and password.<br>The system validates the input.<br>The system creates the account and stores the user record.<br>The system directs the user to the health profile setup screen. |
| Alternative Flow | 3a. If the email address is already registered or the input is invalid, the<br>system displays an error message and requests correction. |
| Post-condition | A new user account exists in the system. |

##### Use Case 2: Log In

**Table 3.5: Log In use case**

| Use Case ID | UC-02 |
| --- | --- |
| Use Case Name | Log In |
| Actor | User |
| Description | A registered user signs in to access the application. |
| Pre-condition | The user has a registered account. |
| Main Flow | The user enters an email address and password.<br>The system verifies the credentials.<br>The system opens the home dashboard. |
| Alternative Flow | 2a. If the credentials are incorrect, the system displays an error message and allows the user to retry or reset the password. |
| Post-condition | The user is authenticated and a session is active. |

##### Use Case 3: Manage Health Profile

**Table 3.6: Manage Health Profile use case**

| Use Case ID | UC-03 |
| --- | --- |
| Use Case Name | Manage Health Profile |
| Actor | User |
| Description | The user creates or updates personal and health information used for personalization. |
| Pre-condition | The user is logged in. |
| Main Flow | The user opens the profile screen.<br>The user enters or edits age, gender, height, weight, health conditions, dietary preferences and goal.<br>The user saves the profile.<br>The system validates and stores the profile and recalculates the daily calorie target. |
| Alternative Flow | 4a. If a value is missing or out of range, the system highlights the<br>field and requests correction. |
| Post-condition | The updated profile is stored and used by the recommendation engine and alert system. |

##### Use Case 4: Capture/Upload Food Image

**Table 3.7: Capture/Upload Food Image use case**

| Use Case ID | UC-04 |
| --- | --- |
| Use Case Name | Capture/Upload Food Image |
| Actor | User |
| Description | The user captures a photograph of a meal or selects one from the<br>gallery for recognition. |
| Pre-condition | The user is logged in and has granted camera or gallery permission. |
| Main Flow | The user selects Scan Food.<br>The system opens the camera view with framing guidance.<br>The user captures the image.<br>The user confirms the image.<br>The system uploads the image and invokes Recognize Food Item (UC-05). |
| Alternative Flow | 3a. The user selects an existing image from the gallery. 4a. If the image is blurred or unclear, the user retakes it. |
| Post-condition | The food image is submitted for recognition. |

##### Use Case 5: Recognize Food Item

**Table 3.8: Recognize Food Item use case**

| Use Case ID | UC-05 |
| --- | --- |
| Use Case Name | Recognize Food Item |
| Actors | User, Food Recognition Model (system) |
| Description | The system identifies the food item in the submitted image using the CNN model. |
| Pre-condition | A food image has been submitted (UC-04). |
| Main Flow | The backend forwards the image to the recognition service.<br>The recognition service pre-processes the image and classifies it with the CNN model.<br>The service returns the predicted food label and confidence score.<br>The system retrieves the nutritional values of the food item.<br>The system displays the recognized item and its confidence score to the user. |
| Alternative Flow | 5a. Correct Recognized Food Item (extension): if the prediction is<br>incorrect or the confidence is low, the yk7user selects the correct<br>food item from a searchable list. |
| Post-condition | A confirmed food item is available for portion selection. |

##### Use Case 6: Adjust Portion Size

**Table 3.9: Adjust Portion Size use case**

| Use Case ID | UC-06 |
| --- | --- |
| Use Case Name | Adjust Portion Size |
| Actor | User |
| Description | The user confirms or adjusts the portion size proposed by the system. |
| Pre-condition | A food item has been recognized or selected. |
| Main Flow | The system displays a default portion size for the food item.<br>The user confirms the portion or selects small, medium or large, or adjusts the quantity.<br>The system recalculates the nutritional values for the selected portion. |
| Alternative Flow | None. |
| Post-condition | The portion size of the meal entry is set. |

##### Use Case 7: View Nutritional Information

**Table 3.10: View Nutritional Information use case**

| Use Case ID | UC-07 |
| --- | --- |
| Use Case Name | View Nutritional Information |
| Actor | User |
| Description | The user views the calories and macronutrients of a food item or meal. |
| Pre-condition | A food item and portion size have been determined, or a logged<br>meal exists. |
| Main Flow | The system retrieves nutrient values per 100 g from the nutrition database.<br>The system scales the values to the selected portion.<br>The system displays calories, proteins, carbohydrates and fats. |
| Alternative Flow | 1a. If nutritional data for the item is unavailable, the system informs<br>the user. |
| Post-condition | Nutritional information is displayed to the user. |

##### Use Case 8: Log Meal in Daily Log

**Table 3.11: Log Meal in Daily Log use case**

| Use Case ID | UC-08 |
| --- | --- |
| Use Case Name | Log Meal in Daily Log |
| Actor | User |
| Description | The user saves a confirmed meal to the daily dietary log. |
| Pre-condition | A food item, portion size and nutritional values are available. |
| Main Flow | The user selects the meal type (breakfast, lunch, dinner or snack).<br>The user selects Add to Log.<br>The system stores the meal entry and updates the daily totals.<br>The system triggers evaluation of alerts and recommendations. |
| Alternative Flow | 3a. If the entry cannot be saved because of a network error, the<br>system notifies the user and allows a retry. |
| Post-condition | The meal is stored in the daily log and daily totals are updated. |

##### Use Case 9: View Diet History and Insights

**Table 3.12: View Diet History and Insights use case**

| Use Case ID | UC-09 |
| --- | --- |
| Use Case Name | View Diet History and Insights |
| Actor | User |
| Description | The user reviews past meal logs and visual trends of intake. |
| Pre-condition | The user is logged in and at least one meal has been logged. |
| Main Flow | The user opens the Insights screen.<br>The user selects a period (week or month).<br>The system retrieves the relevant meal logs.<br>The system displays graphs of calorie intake and macronutrient<br>distribution. |
| Alternative Flow | 3a. If no data exists for the selected period, the system displays an<br>empty-state message. |
| Post-condition | Dietary history and insights are displayed. |

##### Use Case 10: View Personalized Recommendations

**Table 3.13: View Personalized Recommendations use case**

| Use Case ID | UC-10 |
| --- | --- |
| Use Case Name | View Personalized Recommendations |
| Actor | User |
| Description | The user views diet suggestions generated from their profile and intake history. |
| Pre-condition | The user has a health profile and logged meals. |
| Main Flow | The user opens the Diet Coach screen.<br>The system generates or retrieves recommendations based on the profile, goal and recent intake.<br>The system displays the recommendations. |
| Alternative Flow | 2a. If insufficient data is available, the system displays general healthy-eating guidance. |
| Post-condition | Personalized recommendations are displayed. |

##### Use Case 11: Receive Health Alerts

**Table 3.14: Receive Health Alerts use case**

| Use Case ID | UC-11 |
| --- | --- |
| Use Case Name | Receive Health Alerts |
| Actor | User |
| Description | The user is notified when an unhealthy eating pattern or risk is detected. |
| Pre-condition | The user has a health profile and logged meals. |
| Main Flow | The system evaluates the daily log against the user's targets and health conditions.<br>The system detects a pattern that exceeds a defined limit.<br>The system creates an alert and sends a notification.<br>The user opens and reads the alert. |
| Alternative Flow | 2a. If no unhealthy pattern is detected, no alert is generated. |
| Post-condition | The alert is stored and marked as read once viewed. |

#### Non-Functional Requirements

The non-functional requirements define the quality attributes that NutriLens must satisfy.

##### Performance
- The recognition result for a food image should be returned to the user within a few seconds under a stable internet connection.
- Navigation between application screens should be smooth and responsive.
- Database queries for daily logs and insights should be optimized so that results are displayed without noticeable delay.

##### Reliability
- The system should store confirmed meal entries without loss, and should inform the user if an entry could not be saved.
- The recognition service should always return a confidence score, so that uncertain predictions can be corrected by the user.
- Failures of the network or server should be handled gracefully with clear error messages.

##### Security
- User passwords shall be stored only in hashed form, and access to the application shall require authentication.
- All communication between the mobile application and the backend shall take place over HTTPS.
- Users shall only be able to access their own profile, images and logs.
- Camera and gallery access shall be requested from the user before use.

##### Usability
- The interface should be simple and require a minimum number of steps to scan and log a meal.
- Portion selection should be possible through simple options (small, medium and large) as well as fine adjustment.
- Information should be presented with clear labels, units and visual indicators.

##### Consistency and Maintainability
- Nutritional values shall be calculated from a single, consistent nutrition database, using consistent units (grams and kilocalories).
- The system shall be modular, so that the recognition model, recommendation rules and nutrition data can be updated independently.

##### Portability
- The mobile application shall run on both Android and iOS devices from a single Flutter code base.

#### Resource Requirements

##### Equipment (Hardware and Software Tools)

The hardware and software tools required for the project, together with the justification for their selection, are listed in Table 3.15.

**Table 3.15: Hardware and software tools with justification**

| Tool / technology | Justification |
| --- | --- |
| Smartphone with camera (Android/iOS) | Required for capturing food images and for running and testing the<br>application on real devices |
| Development computer (minimum 8 GB RAM, Intel Core i5 or above) | Required for application development, backend development and<br>training of the CNN model |
| Flutter | Enables development of a single code base for Android and iOS with<br>a rich set of user interface components [25] |
| Node.js | Provides an efficient, event-driven runtime for building the RESTful<br>backend API [26] |
| Python | The standard language for machine learning, with extensive libraries<br>for image processing and deep learning |
| TensorFlow / PyTorch | Widely used deep learning frameworks that support CNN training, transfer learning and model deployment [27], [28] |
| Firebase / MongoDB | Flexible document-oriented storage suitable for user profiles, meal logs and nutritional data |
| Visual Studio Code | Lightweight IDE with support for Dart/Flutter, JavaScript and Python |

##### Funds

The project primarily uses free and open-source tools. The only potential costs are related to cloud hosting of the backend, AI service and database during deployment, which can be covered by the free tiers of the selected platforms during development.

##### Human Effort

The project is carried out by a group of two students under the guidance of a supervisor. The work is divided into the work packages listed in Table 3.16, which are distributed across the two phases of the final year project (FYP-I and FYP-II).

**Table 3.16: Work breakdown of the project**

| Work package | Main tasks | Phase |
| --- | --- | --- |
| Requirement analysis | Problem study, literature review, requirements specification | FYP-I |
| System design | Architecture, UML models, database design, interface prototype | FYP-I |
| Dataset and nutrition data | Collection and labeling of Pakistani food images; compilation of nutrition data | FYP-I and FYP-II |
| Mobile application | Flutter screens, camera integration, API integration | FYP-I and FYP-II |
| Backend and database | REST API, authentication, meal logging, database | FYP-I and FYP-II |
| AI model | Training, evaluation and deployment of the CNN recognition model | FYP-II |
| Recommendations and alerts | Recommendation rules, alert logic and notifications | FYP-II |
| Testing and documentation | Unit, integration and user testing; final report | FYP-II |

#### Database Requirements

NutriLens requires persistent storage for user accounts, health profiles, captured images, meal logs, nutritional data, recommendations and alerts. The main data entities and their purposes

are summarized in Table 3.17. The relationships between these entities are presented in the entity relationship diagram in Chapter 4.

**Table 3.17: Main data entities of NutriLens**

| Entity | Purpose and key attributes |
| --- | --- |
| User | Stores account information: user ID, name, email and password hash |
| Health Profile | Stores personalization data: age, gender, height, weight, health conditions, dietary preferences and goal |
| Food Item | Localized nutrition database: name, category, standard portion and nutrient values per 100 g |
| Food Image | Stores captured images with the predicted label and confidence score |
| Meal Log | Represents a user's log for a particular date with total calories |
| Meal Entry | Stores an individual logged item: meal type, portion, calories and macronutrients |
| Recommendation | Stores personalized suggestions generated for the user |
| Alert | Stores detected risks: type, message, severity and read status |

In addition to the operational database, the project requires a labeled dataset of Pakistani food images for training and evaluating the CNN model. The dataset must contain sufficient and varied images for each supported food class, captured under different lighting conditions, angles and serving styles.

#### Project Feasibility

A feasibility study was performed to analyze whether the project can be completed successfully within the available time and resources.

##### Technical Feasibility

The project is technically feasible because all the required technologies are mature, well documented and freely available. Flutter supports camera access and cross-platform development, Node.js supports the development of RESTful services, and TensorFlow and PyTorch provide pre-trained CNN models that can be fine-tuned on a Pakistani food dataset through transfer learning. Image classification of food using CNNs has been demonstrated extensively in the literature [6], [24], [5]. The system runs on ordinary smartphones and does not require specialized hardware such as depth sensors.

##### Operational Feasibility

The system is operationally feasible because it fits naturally into the user's daily routine. The user photographs a meal, confirms the recognized item and portion, and the system automatically calculates and records its nutritional values. The hybrid approach keeps the user in control of the final values, while recommendations and alerts are generated automatically from the logged data. The simple workflow reduces the effort required compared with manual logging.

##### Legal and Ethical Feasibility

The proposed system is legally and ethically feasible because:
- it does not break any rule or regulation of the state;
- it is designed purely to assist people in improving their diet and clearly states that it is not a substitute for professional medical advice;
- personal and health data are stored securely, protected by authentication and used only to provide the services of the application; and
- camera and gallery access are requested with the user's explicit permission.

#### Summary

This chapter specified the requirements of NutriLens. Hardware and software interface requirements were defined, fifteen functional requirements were listed and traced to the system modules, and the use case model was presented together with detailed descriptions of eleven use cases. Non-functional requirements for performance, reliability, security, usability, consistency and portability were specified. The chapter also described the resource and database requirements and established the technical, operational, legal and ethical feasibility of the project. The next chapter models the system design.

CHAPTER 4

SYSTEM MODELLING

#### Introduction

This chapter presents the design of the NutriLens system. It describes the overall system architecture, the adopted design approach and the high-fidelity interface prototype. The architecture is then documented using the 4+1 view model, including class, activity, sequence, state, component and deployment diagrams. The chapter also presents the entity relationship diagram of the database and reports the current development status of the project.

#### System Design

NutriLens follows a layered, client–server architecture consisting of four layers, as shown in Figure 4.1.

**Figure 4.1: System architecture of NutriLens**

![image7.jpeg](document-figures/image7.jpeg)
- Presentation layer: The Flutter mobile application provides the user interface for authentication, profile management, image capture, recognition results, portion selection, daily logs, insights, recommendations and alerts.
- Application layer: A Node.js backend exposes a RESTful API and contains the services for authentication, user profiles, meal logging, nutrition analysis, the recommendation engine and alerts.
- AI inference layer: A Python service pre-processes the food image and classifies it using the trained CNN model (TensorFlow or PyTorch), returning the food label and confidence score.
- Data layer: The application database (Firebase or MongoDB) stores users, profiles, meal logs, recommendations and alerts, and the localized nutrition database stores the nutrient values of Pakistani food items.

The mobile application communicates with the backend over HTTPS using JSON messages. The backend forwards images to the AI inference service and accesses the databases, so the mobile application never communicates directly with the model or the database. This separation allows the recognition model to be retrained and redeployed without changes to the mobile application.

#### Design Approach

There are two basic design approaches in software engineering: the top-down approach, in which the system is decomposed from a high-level view into progressively smaller components, and the bottom-up approach, in which small components are developed first and then integrated into larger subsystems.

NutriLens adopts the top-down design approach. The design started with the overall goal of automated dietary tracking, which was decomposed into the seven modules defined in the proposal: image acquisition, food recognition, portion size estimation, nutrition analysis, user profile, recommendation engine, and alerts and notifications. Each module was then refined into services, classes and data entities. This approach ensures that every component can be traced back to a system objective and that the interfaces between modules are defined before detailed implementation begins. Within each module, components are implemented and tested incrementally in line with the Agile process model described in Chapter 1.

#### Interface Design

##### High Fidelity Prototype

A high-fidelity prototype of the NutriLens mobile application was designed to define the screen layout, navigation and visual style before implementation. The prototype uses a consistent green color theme associated with health, a bottom navigation bar (Home, Log, Scan, Insights and Profile) and a central Scan button that gives quick access to the main feature. The values shown in the prototype screens are illustrative sample data and do not represent measured results of the system.

Figure 4.2 shows the login screen and the health profile setup screen, through which the user provides the personal information used for personalization.

![image8.jpeg](document-figures/image8.jpeg)

**Figure 4.2: High-fidelity prototype of the login and health profile screens**

Figure 4.3 shows the home dashboard, which summarizes the calories consumed against the daily target together with macronutrient progress, and the food scanning screen, which guides the user to place the meal inside the camera frame.

![image9.jpeg](document-figures/image9.jpeg)

**Figure 4.3: High-fidelity prototype of the home dashboard and food scanning screens**

Figure 4.4 shows the recognition result screen, where the user can confirm or correct the recognized dish and select the portion size, and the daily log screen, which lists the logged meals and daily totals.

![image10.jpeg](document-figures/image10.jpeg)

**Figure 4.4: High-fidelity prototype of the recognition result and daily log screens**

Figure 4.5 shows the insights screen, which presents weekly calorie intake and macronutrient distribution, and the diet coach screen, which displays health alerts and personalized recommendations.

![image11.png](document-figures/image11.png)

**Figure 4.5: High-fidelity prototype of the insights and diet coach screens**

#### 4+1 View Model of Architecture

The 4+1 view model describes a software architecture using four views (logical, process, development and physical), which are illustrated and validated by a fifth view consisting of scenarios or use cases [29]. Table 4.1 lists the views applicable to NutriLens and the diagrams used to represent them. The scenario view is represented by the use case model presented in Chapter 3.

**Table 4.1: Views of the 4+1 model and the corresponding NutriLens diagrams**

| View | Concern | NutriLens diagram(s) |
| --- | --- | --- |
| Logical view | Functionality provided to the users | Class diagram |
| Process view | Dynamic behavior and interactions at run time | Activity, sequence and state diagrams |
| Development view | Organization of software components | Component diagram |
| Physical view | Mapping of software to hardware nodes | Deployment diagram |
| Scenarios (+1) | Use cases that tie the views together | Use case diagram (Chapter 3) |

##### Logical View

The logical view of NutriLens is represented by the class diagram shown in Figure 4.6. A User has exactly one HealthProfile and maintains a MealLog for each day. A MealLog is composed of one or more MealEntry objects, each of which refers to a FoodItem in the localized nutrition database and may be associated with the FoodImage from which it was recognized. The RecognitionService produces a RecognitionResult for each FoodImage, while the RecommendationEngine and AlertService create Recommendation and Alert objects for the user.

![image12.jpeg](document-figures/image12.jpeg)

**Figure 4.6: Class diagram of NutriLens**

##### Process View

The process view describes the dynamic behavior of the system using activity, sequence and state diagrams.

Activity diagram: Figure 4.7 shows the main workflow of scanning and logging a meal. After the image is captured and checked, it is uploaded and classified. If the confidence of the prediction is not acceptable, the user selects the correct food item. The user then adjusts the portion, the nutritional values are calculated and the meal is saved, after which alerts and recommendations are updated.

![image13.jpeg](document-figures/image13.jpeg)

**Figure 4.7: Activity diagram for scanning and logging a meal**

Sequence diagram: Figure 4.8 shows the interaction between the user, the mobile application, the backend API, the recognition service and the databases during food recognition and meal logging.

![image14.png](document-figures/image14.png)

**Figure 4.8: Sequence diagram for food recognition and meal logging**

State diagram: Figure 4.9 shows the states of a food scan, from the idle state through capturing, recognition and portion adjustment to the logged state.

![image15.png](document-figures/image15.png)

**Figure 4.9: State diagram of a food scan**

##### Development View

The development view is represented by the component diagram in Figure 4.10. The mobile application consists of the UI screens, camera module and API client components. The backend contains a REST API router that dispatches requests to the authentication, user profile, meal logging, nutrition analysis, recommendation and alert components. The AI inference service contains the image pre-processor and the CNN food classifier, while the data storage contains the application database and the localized nutrition database.

![image16.jpeg](document-figures/image16.jpeg)

**Figure 4.10: Component diagram of NutriLens**

##### Physical View

The physical view is represented by the deployment diagram in Figure 4.11. The NutriLens mobile application runs on the user's Android or iOS smartphone and communicates over HTTPS with the application server, which hosts the Node.js REST API. The application server communicates with the AI inference server, which hosts the trained CNN model, and with the database server, which hosts the application database and the localized nutrition database.

![image17.jpeg](document-figures/image17.jpeg)

**Figure 4.11: Deployment diagram of NutriLens**

#### Entity Relationship Diagram

The entity relationship diagram (ERD) of the NutriLens database is shown in Figure 4.12 using crow's foot notation. Each USER has one HEALTH_PROFILE and may have many MEAL_LOG, FOOD_IMAGE, RECOMMENDATION and ALERT records. Each

MEAL_LOG contains one or more MEAL_ENTRY records, each of which refers to exactly one FOOD_ITEM in the localized nutrition database and optionally to the FOOD_IMAGE from which it was recognized.

![image18.jpeg](document-figures/image18.jpeg)

**Figure 4.12: Entity relationship diagram of NutriLens**

#### Current Development Status

At the time of writing, approximately 40% of the project has been completed. The requirements analysis, literature review and system design presented in Chapters 1 to 4 are complete, and the implementation of the core modules has started. The status of each work item is summarized in Table 4.2.

**Table 4.2: Current development status of NutriLens**

| Work item | Status | Remarks |
| --- | --- | --- |
| Requirement analysis and literature review | Completed | Documented in Chapters 1, 2 and 3 |
| System design and modelling | Completed | Architecture, UML diagrams and ERD presented in this chapter |
| High-fidelity interface prototype | Completed | Screen designs shown in Figure 4.2 to Figure 4.5 |
| Development environment setup | Completed | Flutter, Node.js, Python and database environments configured |
| Mobile application (authentication, profile and camera screens) | In progress | Core screens under development in Flutter |
| Backend API and database schema | In progress | Authentication and user profile services under development |
| Pakistani food image dataset | In progress | Image collection, labeling and pre-processing |
| Localized nutrition database | In progress | Compilation of nutrient values for supported food items |
| CNN model training and evaluation | Planned | To begin once the dataset is prepared |
| Portion estimation and nutrition analysis | Planned | To be integrated with the recognition service |
| Recommendation engine and alerts | Planned | Rule design based on the user profile and intake history |
| Insights, testing and deployment | Planned | To be completed in the final phase |

The remaining work will be completed in subsequent sprints, following the Agile process model. The next sprints focus on completing the dataset and the core application screens, training and evaluating the CNN model, and integrating the recognition service with the backend.

#### Summary

This chapter presented the design of NutriLens. The four-layer architecture separates the Flutter mobile application, the Node.js backend, the Python AI inference service and the data layer. The top-down design approach was adopted to decompose the system into its seven modules. The high-fidelity prototype defined the main screens of the application, and the 4+1 view model documented the system through class, activity, sequence, state, component and deployment diagrams, supported by the use case model. The entity relationship diagram defined the database structure, and the current development status showed that the analysis and design phases are complete while the implementation of the core modules is in progress.

### REFERENCES
- World Health Organization, "Healthy diet," Fact sheet, Apr. 2020. [Online]. Available: https://www.who.int/news-room/fact-sheets/detail/healthy-diet
- MyFitnessPal, Inc., "MyFitnessPal." [Online]. Available: https://www.myfitnesspal.com/
- Google LLC, "Google Fit." [Online]. Available: https://www.google.com/fit/
- Y. LeCun, Y. Bengio, and G. Hinton, "Deep learning," Nature, vol. 521, no. 7553, pp. 436–444, May 2015.
- W. Min, S. Jiang, L. Liu, Y. Rui, and R. Jain, "A survey on food computing," ACM Computing Surveys, vol. 52, no. 5, pp. 1–36, 2019.
- L. Bossard, M. Guillaumin, and L. Van Gool, "Food-101 – Mining discriminative components with random forests," in Proc. European Conf. Computer Vision (ECCV), Zurich, Switzerland, 2014, pp. 446–461.
- Y. Kawano and K. Yanai, "Automatic expansion of a food image dataset leveraging existing categories with domain adaptation," in Proc. ECCV Workshop on Transferring and Adapting Source Knowledge in Computer Vision, 2014, pp. 3–17.
- J. Chen and C.-W. Ngo, "Deep-based ingredient recognition for cooking recipe retrieval," in Proc. 24th ACM Int. Conf. Multimedia, Amsterdam, The Netherlands, 2016, pp. 32–41.
- United Nations General Assembly, "Transforming our world: The 2030 Agenda for Sustainable Development," Resolution A/RES/70/1, Oct. 2015.
- K. Schwaber and J. Sutherland, "The Scrum Guide," Nov. 2020. [Online]. Available: https://scrumguides.org/
- I. Sommerville, Software Engineering, 10th ed. Boston, MA, USA: Pearson, 2016.
- F. P.-W. Lo, Y. Sun, J. Qiu, and B. Lo, "Image-based food classification and volume estimation for dietary assessment: A review," IEEE J. Biomedical and Health Informatics, vol. 24, no. 7, pp. 1926–1939, Jul. 2020.
- Food and Agriculture Organization of the United Nations, "Food energy – methods of analysis and conversion factors," FAO Food and Nutrition Paper 77, Rome, Italy, 2003.
- M. D. Mifflin, S. T. St Jeor, L. A. Hill, B. J. Scott, S. A. Daugherty, and Y. O. Koh, "A new predictive equation for resting energy expenditure in healthy individuals," American Journal of Clinical Nutrition, vol. 51, no. 2, pp. 241–247, 1990.
- A. Krizhevsky, I. Sutskever, and G. E. Hinton, "ImageNet classification with deep convolutional neural networks," in Advances in Neural Information Processing Systems 25, 2012, pp. 1097–1105.
- K. He, X. Zhang, S. Ren, and J. Sun, "Deep residual learning for image recognition," in Proc. IEEE Conf. Computer Vision and Pattern Recognition (CVPR), Las Vegas, NV, USA, 2016, pp. 770–778.
- S. J. Pan and Q. Yang, "A survey on transfer learning," IEEE Trans. Knowledge and Data Engineering, vol. 22, no. 10, pp. 1345–1359, Oct. 2010.
- M. Sandler, A. Howard, M. Zhu, A. Zhmoginov, and L.-C. Chen, "MobileNetV2: Inverted residuals and linear bottlenecks," in Proc. IEEE/CVF Conf. Computer Vision and Pattern Recognition (CVPR), Salt Lake City, UT, USA, 2018, pp. 4510–4520.
- M. Tan and Q. V. Le, "EfficientNet: Rethinking model scaling for convolutional neural networks," in Proc. 36th Int. Conf. Machine Learning (ICML), Long Beach, CA, USA, 2019, pp. 6105–6114.
- A. Meyers et al., "Im2Calories: Towards an automated mobile vision food diary," in Proc. IEEE Int. Conf. Computer Vision (ICCV), Santiago, Chile, 2015, pp. 1233–1241.
- P. Pouladzadeh, S. Shirmohammadi, and R. Al-Maghrabi, "Measuring calorie and nutrition from food image," IEEE Trans. Instrumentation and Measurement, vol. 63, no. 8, pp. 1947–1956, Aug. 2014.
- U.S. Department of Agriculture, Agricultural Research Service, "FoodData Central." [Online]. Available: https://fdc.nal.usda.gov/
- Department of Agricultural Chemistry and Human Nutrition, NWFP Agricultural University Peshawar, Food Composition Table for Pakistan (Revised 2001). Islamabad, Pakistan: Ministry of Planning and Development, Government of Pakistan, 2001.
- S. Mezgec and B. Koroušić Seljak, "NutriNet: A deep learning food and drink image recognition system for dietary assessment," Nutrients, vol. 9, no. 7, Art. no. 657, 2017.
- Google LLC, "Flutter documentation." [Online]. Available: https://docs.flutter.dev/
- OpenJS Foundation, "Node.js documentation." [Online]. Available: https://nodejs.org/docs/
- M. Abadi et al., "TensorFlow: A system for large-scale machine learning," in Proc. 12th USENIX Symp. Operating Systems Design and Implementation (OSDI), Savannah, GA, USA, 2016, pp. 265–283.
- A. Paszke et al., "PyTorch: An imperative style, high-performance deep learning library," in Advances in Neural Information Processing Systems 32, 2019, pp. 8024–8035.
